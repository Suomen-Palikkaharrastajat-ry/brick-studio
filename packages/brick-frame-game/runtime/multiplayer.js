/**
 * 2-4 Player Online Multiplayer Manager for Brick Family Games.
 * Powered by WebRTC DataChannels and a WebSocket signalling service.
 *
 * Topology: the host runs a `Broadcaster` with one DataChannel per joined
 * player; players run a `Viewer` connected to the host only.
 *
 * Vehicle models are sent once per peer, never inside room updates (see
 * `vehicle-registry.js`):
 *
 *   - `room_state` and `telemetry` carry each player's `vehicleId` and a
 *     `vehicleReady` flag (the host holds that payload), never the payload.
 *   - A joiner's first `join` carries its `vehicleId` and, once, its payload.
 *   - A peer that sees an id it does not have asks the host with
 *     `{type:'need', ids}`. The host answers once per peer from its cache, or
 *     asks the owning player first and answers when the payload arrives.
 *   - When a payload becomes available it is handed to Elm once per room
 *     session through `multiplayerVehicleLoaded` as `{ id, payload }`.
 *   - Peers that still send an inline `vehicleHash` keep working: the inline
 *     value is registered as a payload by its id.
 *
 * Elm ports used (all optional):
 *   createMultiplayerRoom { roomId, courseId, name, vehicleHash }
 *   joinMultiplayerRoom { roomId, name, vehicleHash }
 *   setMultiplayerVehicle payload        change the local vehicle in a room
 *   sendMultiplayerTelemetry { pos, rot, speed, progress, finished, finishTime?, events? }
 *   sendMultiplayerEvents [ { kind, at, pos, ... } ]   this player's new events
 *   startMultiplayerCountdown ()
 *   leaveMultiplayerRoom ()
 *   multiplayerRoomStateChanged <- room state with players[].vehicleId
 *   multiplayerVehicleLoaded <- { id, payload }
 *   multiplayerError <- message
 *
 * Events (a smash, a bump) are told, not inferred: each player adds its own
 * new events to its telemetry as `events`, a list the host passes on as is
 * inside that player's `room_state` entry. An event is a small object
 * `{ kind, id, at, pos, ... }` whose `id` this runtime gives it (unique per
 * sender and session); the rest is the game's own. A sender repeats each event
 * for `EVENT_TTL_MS` (at most `MAX_EVENTS` at once), the host keeps each one
 * for as long after it first saw it, and every page hands each event of the
 * other players to Elm once, in `multiplayerRoomStateChanged` as
 * `events: [{ slot, ...event }]`, deduplicated by (slot, id). Events travel
 * over the same DataChannels as telemetry, never through the signalling.
 *
 * All multiplayer state is kept in memory, unless `resilient: true` (below).
 *
 * ── Resilient rooms (`createMultiplayerManager(ports, url, { resilient: true })`)
 *
 * Off by default; `bootGame({ multiplayer: { resilient: true } })` turns it
 * on. Then:
 *
 *   - Each tab has a stable `playerId` (sessionStorage `brick-mp.playerId`,
 *     re-made when a duplicated tab is found over BroadcastChannel
 *     `brick-mp`). `join` carries `{ playerId, tabId, lastSlot }`; the host
 *     gives a returning player its seat back, with its progress, and keeps a
 *     dropped player's seat for `MP_TIMING.RECONNECT_GRACE_MS`. A join that
 *     claims the host's id, or a seat still open from another tab, gets a
 *     fresh id (`assignedPlayerId` in its welcome), never that seat.
 *   - The host pings every guest every `HOST_PING_MS`; a guest that hears
 *     nothing for `HOST_SILENCE_MS`, sees its channel close or the room
 *     close, or gets `host_leaving`, reports `host_lost` with a deadline.
 *   - The host's signalling reconnects on its own (`Broadcaster` option
 *     `reconnect`); the host reports `reconnecting` meanwhile.
 *   - Host and guests save their room in sessionStorage
 *     (`brick-mp.session.<ROOM>`, about once a second and on `pagehide`), so
 *     a reload resumes it: `resumeOrJoin(roomId, name, vehicle)` (what the
 *     `joinMultiplayerRoom` port and the `#room=` auto-join use) re-opens the
 *     room as its host for up to `HOST_RESUME_WINDOW_MS`, and otherwise joins
 *     as a player with the old seat. A reloading host tells the guests
 *     (`host_leaving`, reason `reload`) so they wait for it.
 *   - Host migration: a guest that lost its host waits `GRACE_*_MS` (by the
 *     reason), then the connected players of the last room state try to take
 *     the room over in seat order, `CANDIDATE_STAGGER_MS` apart; the worker
 *     lets only one broadcaster in, and the others rejoin it. The new host
 *     keeps its seat, the course, capacity and status (a countdown restarts),
 *     and the other seats until their players rejoin. A host that leaves on
 *     purpose names a successor (`host_leaving`, reason `leave`), who takes
 *     over at once; the room is closed only when nobody else is in it. A host
 *     whose signalling has failed for `DEMOTE_AFTER_MS` with no guest left
 *     becomes a guest (it takes the room back if nobody hosts it).
 *   - Elm hears of all this through the `multiplayerConnectionChanged` port
 *     (see `connectionMessage` and `Game.Multiplayer.decodeConnection`).
 *     `multiplayerRoomStateChanged` is unchanged, except that a page's `role`
 *     can change in the middle of a session (a reloaded host that could not
 *     take its room back becomes a player).
 *
 * See `docs/multiplayer-resilience.md` in this package for how a game wires it.
 */
import { Broadcaster, Viewer, randomRoomId, DEFAULT_SIGNALING_URL } from './share.js'
import { VehicleExchange, MAX_VEHICLE_PARTS, vehicleIdFor } from './vehicle-registry.js'

const HOST_PEER = 'host'
const DEFAULT_CAPACITY = 4 // rooms from hosts that did not say how many
const MAX_CAPACITY = 8

/**
 * Timings of resilient rooms (ms). Their order matters: a reloading host
 * tries to take its room back (`HOST_RESUME_WINDOW_MS`) well before its
 * guests stop waiting for it (`GRACE_RELOAD_MS`), and a guest declares the
 * host lost only after missing a few pings (`HOST_SILENCE_MS`).
 */
export const MP_TIMING = Object.freeze({
  /** The host pings every guest this often. */
  HOST_PING_MS: 2000,
  /** A guest that hears nothing from its host this long reports it lost. */
  HOST_SILENCE_MS: 6000,
  /** The host keeps a dropped player's seat (and progress) this long. */
  RECONNECT_GRACE_MS: 60000,
  /** A reloaded host tries to re-open its room for this long. */
  HOST_RESUME_WINDOW_MS: 10000,
  /** Delays between a reloaded host's attempts (the last one repeats). */
  HOST_RESUME_RETRY_MS: [500, 1000, 1500, 2000, 3000],
  /** How long guests wait for the host, by what they know of its leaving. */
  GRACE_LEAVE_MS: 3000,
  GRACE_RELOAD_MS: 20000,
  GRACE_UNEXPLAINED_MS: 15000,
  /** The n-th candidate to take over a room waits n times this much more. */
  CANDIDATE_STAGGER_MS: 3000,
  /** A named successor retries a refused takeover this often, this long. */
  SUCCESSOR_RETRY_MS: 500,
  SUCCESSOR_WINDOW_MS: 5000,
  /** A host whose signalling has failed this long, with no guest left, becomes a guest. */
  DEMOTE_AFTER_MS: 10000,
  /** A saved room is resumed only if saved within this time. */
  SESSION_MAX_AGE_MS: 120000,
  /** The saved room is refreshed this often. */
  SESSION_SAVE_MS: 1000,
  /** How long a new tab waits for another tab with its player id to answer. */
  DUPLICATE_PROBE_MS: 150,
  /** How long a change of host is announced. */
  NOTICE_MS: 6000,
  /** How often the connection is checked. */
  MONITOR_MS: 500,
  /** A candidate refused a takeover tries again at most this many times. */
  MAX_TAKEOVER_RETRIES: 3,
})

/** How long a leaving host keeps its channels for its `host_leaving` to go out. */
const LEAVE_FLUSH_MS = 300

const PLAYER_ID_KEY = 'brick-mp.playerId'
const TAB_ID_KEY = 'brick-mp.tabId'
const NAME_KEY = 'brick-mp.name'
const VEHICLE_KEY = 'brick-mp.vehicle'
const SESSION_PREFIX = 'brick-mp.session.'
const TAB_CHANNEL = 'brick-mp'

function randomId(len = 12) {
  const alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789'
  let id = ''
  const rnd = new Uint32Array(len)
  if (typeof crypto !== 'undefined' && crypto.getRandomValues) crypto.getRandomValues(rnd)
  else for (let i = 0; i < len; i++) rnd[i] = Math.floor(Math.random() * 0xffffffff)
  for (let i = 0; i < len; i++) id += alphabet[rnd[i] % alphabet.length]
  return id
}

function defaultStorage() {
  try {
    return globalThis.sessionStorage || null
  } catch {
    return null
  }
}

function validPlayerId(id) {
  return typeof id === 'string' && id.length > 0 && id.length <= 64
}

/** How long a sender repeats an event, and the host keeps it (ms). */
export const EVENT_TTL_MS = 2000
/** Most events one player's telemetry or room entry carries at once. */
export const MAX_EVENTS = 8
/** How long a page remembers an event id, to apply each event once (ms). */
export const EVENT_SEEN_MS = 10000
const MAX_EVENT_BYTES = 512

/**
 * A copy of one event as it may travel, or null: an object with a short
 * string `kind` and an `id`, at most `MAX_EVENT_BYTES` of JSON. Everything
 * else in it is passed on unchanged.
 */
export function cleanEvent(ev) {
  if (!ev || typeof ev !== 'object' || Array.isArray(ev)) return null
  if (typeof ev.kind !== 'string' || !ev.kind || ev.kind.length > 16) return null
  const id = typeof ev.id === 'number' && Number.isFinite(ev.id) ? String(ev.id) : ev.id
  if (typeof id !== 'string' || !id || id.length > 40) return null
  let raw
  try {
    raw = JSON.stringify({ ...ev, id })
  } catch {
    return null
  }
  if (raw.length > MAX_EVENT_BYTES) return null
  return JSON.parse(raw)
}

/**
 * One player's recent events, newest last: each is kept `ttlMs` after it was
 * added, at most `max` at once, and an id is added only once (it is
 * remembered for `seenMs`, so a late repeat of an expired event stays out).
 */
export class EventLog {
  constructor({ ttlMs = EVENT_TTL_MS, max = MAX_EVENTS, seenMs = EVENT_SEEN_MS, now = () => Date.now() } = {}) {
    this.ttlMs = ttlMs
    this.max = max
    this.seenMs = seenMs
    this.now = now
    this.entries = []
    this.seen = new Map()
  }

  prune() {
    const t = this.now()
    this.entries = this.entries.filter((e) => t - e.t < this.ttlMs)
    if (this.entries.length > this.max) this.entries = this.entries.slice(-this.max)
    for (const [id, at] of this.seen) if (t - at >= this.seenMs) this.seen.delete(id)
  }

  /** Add an event (cleaned first); false when it is invalid or already seen. */
  add(ev) {
    const clean = cleanEvent(ev)
    if (!clean) return false
    this.prune()
    if (this.seen.has(clean.id)) return false
    const t = this.now()
    this.seen.set(clean.id, t)
    this.entries.push({ ev: clean, t })
    this.prune()
    return true
  }

  /** The events still current, oldest first. */
  list() {
    this.prune()
    return this.entries.map((e) => e.ev)
  }

  clear() {
    this.entries = []
    this.seen.clear()
  }
}

/**
 * What a page has applied: `take(slot, events)` returns the events of that
 * player it has not seen before, each with its `slot`, and remembers their
 * (slot, id) for `seenMs`, so each event is handed on once per page.
 */
export class EventInbox {
  constructor({ seenMs = EVENT_SEEN_MS, now = () => Date.now() } = {}) {
    this.seenMs = seenMs
    this.now = now
    this.seen = new Map()
  }

  take(slot, events) {
    if (!Array.isArray(events) || !events.length) return []
    const t = this.now()
    for (const [key, at] of this.seen) if (t - at >= this.seenMs) this.seen.delete(key)
    const fresh = []
    for (const ev of events.slice(-MAX_EVENTS)) {
      const clean = cleanEvent(ev)
      if (!clean) continue
      const key = `${slot}:${clean.id}`
      if (this.seen.has(key)) continue
      this.seen.set(key, t)
      fresh.push({ ...clean, slot })
    }
    return fresh
  }

  clear() {
    this.seen.clear()
  }
}

/** Players a room holds: 2 to 8, the default 4 when the host did not say. */
export function clampCapacity(value) {
  const n = Math.floor(Number(value))
  if (!Number.isFinite(n)) return DEFAULT_CAPACITY
  return Math.min(MAX_CAPACITY, Math.max(2, n))
}

function readPendingRoomId() {
  try {
    const hash = (typeof window !== 'undefined' && window.location && window.location.hash) || ''
    const match = hash.match(/[#&](?:room|join)=([A-Za-z0-9]{4,12})/i)
    return match ? match[1].toUpperCase() : ''
  } catch {
    return ''
  }
}

/**
 * The multiplayer runtime of a page. `options`:
 *
 *   - `resilient`: reconnect, resume and (host) migration, see the header.
 *     Off by default.
 *   - `storage`: a Storage for the resilient player id and saved room
 *     (default `sessionStorage`), `BroadcastChannel` (default the global; null
 *     skips the duplicate-tab check), `window` (an event target for
 *     `pagehide`/`pageshow`, default the global).
 *   - `now`, `setTimeout`, `clearTimeout`, `setInterval`, `clearInterval`:
 *     clock and timers, for tests.
 *   - `Broadcaster`, `Viewer`: the transport classes, for tests.
 */
export function createMultiplayerManager(ports, signalingUrl = DEFAULT_SIGNALING_URL, options = {}) {
  const BroadcasterClass = options.Broadcaster || Broadcaster
  const ViewerClass = options.Viewer || Viewer
  const debug = Boolean(options.debug ?? (typeof globalThis !== 'undefined' && globalThis.__BRICK_MP_DEBUG))
  const resilient = Boolean(options.resilient)
  const timers = {
    setTimeout: options.setTimeout || ((fn, ms) => setTimeout(fn, ms)),
    clearTimeout: options.clearTimeout || ((id) => clearTimeout(id)),
    setInterval: options.setInterval || ((fn, ms) => setInterval(fn, ms)),
    clearInterval: options.clearInterval || ((id) => clearInterval(id)),
  }
  const storage = resilient ? (options.storage !== undefined ? options.storage : defaultStorage()) : null
  const transportTimers = options.setTimeout ? timers : {}
  const getDefaultName = typeof options.getDefaultName === 'function' ? options.getDefaultName : null
  const onRoomCodeChanged =
    typeof options.onRoomCodeChanged === 'function' ? options.onRoomCodeChanged : null
  let lastReportedRoomCode = ''

  function preferDefaultName(rawName) {
    const clean = String(rawName ?? '').trim()
    const generic = /^(?:host|player|isäntä|pelaaja|rakentaja)(?:\s+\d+)?$/i
    if ((!clean || generic.test(clean)) && getDefaultName) {
      const fromClub = String(getDefaultName() ?? '').trim()
      if (fromClub) return fromClub
    }
    return clean
  }

  let broadcaster = null
  let viewer = null
  let role = null // 'host' | 'player'
  let roomId = null
  let roomCourseId = ''
  let lastRoomId = ''
  let mySlot = 1
  let roomCapacity = DEFAULT_CAPACITY
  let myName = 'Player'
  let myVehicleId = ''
  let myVehicleReady = Promise.resolve('')
  let roomStatus = 'lobby' // 'lobby' | 'countdown' | 'in_race' | 'finished'
  let countdownSeconds = 3
  let countdownTimer = null
  let session = 0
  let joinSent = false
  let lastTelemetryKey = ''
  let lastTelemetry = null

  const now = options.now || (() => Date.now())
  const eventOptions = { now }

  // ── Resilient state (unused unless `resilient`) ──────────────────────────
  let myPlayerId = ''
  // Per tab, kept across reloads (sessionStorage), so a reloaded page whose
  // old channel the host still sees open is known as the same tab.
  let tabId = randomId(8)
  const playerSlots = new Map() // host: playerId -> slot
  const purgeTimers = new Map() // host: slot -> timer of a dropped seat
  let pingTimer = null
  let monitorTimer = null
  let resumeTimer = null
  let lastSave = 0
  let lastSlotHint = 0 // guest: the seat to ask for (a resumed session)
  let connState = 'none' // none|connecting|connected|reconnecting|host_lost|migrating
  let connDeadline = null
  let lostReason = ''
  let lostAt = 0
  let lastHostMsgAt = 0
  let hostSlot = 1
  let hostPlayerId = ''
  let notice = '' // '' | 'became_host' | 'host_changed' | 'rejoined_as_player'
  let noticeName = ''
  let noticeUntil = 0
  let pendingRejoinNotice = false
  let hostDisconnectedAt = 0 // host: when its signalling dropped (0: up)
  let everHadGuest = false // host: a guest joined this room (on this page)
  const viewerLastMsg = new Map() // host: viewerId -> when it last sent anything
  let lastGuestPing = 0
  let lastRoomSnapshot = null // guest: the latest room_state, for a takeover
  let successorId = '' // guest: the player the leaving host named
  let takeoverTimer = null
  let orphanTimer = null
  let lastConnectionKey = ''
  let identitySettled = true
  const identityQueue = []

  // This player's own recent events (sent with every telemetry while current).
  const myEvents = new EventLog(eventOptions)
  // Host only: slot -> EventLog of what that player told the host.
  const eventLogs = new Map()
  // The other players' events this page has already handed to Elm.
  const inbox = new EventInbox(eventOptions)
  let eventPrefix = ''
  let eventCounter = 0

  // Slot (1..4) -> player record. On the host this is authoritative; on a
  // player it mirrors the latest room_state.
  const players = new Map()
  const viewerSlotMap = new Map() // viewerId -> slot (2..4)
  const legacyInline = new Map() // peer -> last inline vehicleHash seen
  const deliveredToElm = new Set()

  function log(...args) {
    if (debug) console.log('[multiplayer]', ...args)
  }

  function reportError(message) {
    log('error', message)
    ports?.multiplayerError?.send(String(message))
  }

  function send(peerId, msg) {
    if (role === 'host' && broadcaster) {
      const ok = broadcaster.sendTo(peerId, msg)
      if (ok && msg.type === 'vehicle') log('sent vehicle', msg.id, 'to', peerId)
      return ok
    }
    if (role === 'player' && viewer && peerId === HOST_PEER) {
      const ok = viewer.sendMessage(msg)
      if (ok && msg.type === 'vehicle') log('sent vehicle', msg.id, 'to host')
      return ok
    }
    return false
  }

  const exchange = new VehicleExchange({
    send,
    maxParts: options.maxParts ?? MAX_VEHICLE_PARTS,
    retryMs: options.retryMs,
    maxRetries: options.maxRetries,
    setTimeout: options.setTimeout,
    clearTimeout: options.clearTimeout,
    subtle: options.subtle,
    onPayload: (id) => {
      log('payload available', id)
      if (role === 'host') {
        let changed = false
        for (const p of players.values()) {
          if (p.vehicleId === id && !p.vehicleReady) {
            p.vehicleReady = true
            changed = true
          }
        }
        if (changed) broadcastRoomState()
      }
      deliverVehicles()
    },
    onError: (message) => reportError(message),
    // The host relays: ask the player that announced an id someone needs.
    sourceFor: (id) => {
      if (role !== 'host') return null
      for (const [viewerId, slot] of viewerSlotMap) {
        if (players.get(slot)?.vehicleId === id) return viewerId
      }
      return null
    },
  })

  /** Register the local payload; resolves to its id ('' when there is none). */
  function setLocalVehicle(payload) {
    const text = typeof payload === 'string' ? payload : ''
    if (!text) {
      myVehicleId = ''
      myVehicleReady = Promise.resolve('')
      return myVehicleReady
    }
    if (resilient) storageSet(VEHICLE_KEY, text)
    myVehicleReady = exchange.register(text).then(
      (id) => {
        myVehicleId = id
        return id
      },
      (err) => {
        reportError(err?.message || err)
        myVehicleId = ''
        return ''
      },
    )
    return myVehicleReady
  }

  /** Accept an inline payload from an older peer (or an older host). */
  async function registerInline(peer, payload) {
    if (typeof payload !== 'string' || !payload) return ''
    if (legacyInline.get(peer)?.payload === payload) return legacyInline.get(peer).id
    const id = await vehicleIdFor(payload, { subtle: options.subtle })
    legacyInline.set(peer, { payload, id })
    if (!exchange.has(id)) exchange.store(id, payload, peer)
    return exchange.has(id) ? id : ''
  }

  function publicPlayer(p) {
    return {
      slot: p.slot,
      id: p.id || '',
      name: p.name || `Player ${p.slot}`,
      vehicleId: p.vehicleId || '',
      vehicleReady: Boolean(p.vehicleReady),
      pos: p.pos || [0, 0, 0],
      rot: p.rot || [0, 0, 0],
      speed: Number(p.speed) || 0,
      progress: Number(p.progress) || 0,
      finished: Boolean(p.finished),
      finishTime: p.finishTime !== undefined && p.finishTime !== null ? Number(p.finishTime) : undefined,
      events: eventsOf(p),
      ...(resilient ? { playerId: p.playerId || '', connected: p.connected !== false } : {}),
    }
  }

  /** A player's current events: from the host's own logs, or as received. */
  function eventsOf(p) {
    if (role === 'host') {
      const log = p.slot === mySlot ? myEvents : eventLogs.get(p.slot)
      return log ? log.list() : []
    }
    return Array.isArray(p.events) ? p.events : []
  }

  /** The other players' events this page has not handed to Elm yet. */
  function freshEvents() {
    const fresh = []
    for (const p of players.values()) {
      if (p.slot === mySlot) continue
      fresh.push(...inbox.take(p.slot, eventsOf(p)))
    }
    return fresh
  }

  /** Host: keep what a player told about its own events. */
  function storeEvents(slot, events) {
    if (!Array.isArray(events) || !events.length) return
    let log = eventLogs.get(slot)
    if (!log) {
      log = new EventLog(eventOptions)
      eventLogs.set(slot, log)
    }
    for (const ev of events.slice(-MAX_EVENTS)) log.add(ev)
  }

  /** Give this player's new events their ids and keep them to send. */
  function addLocalEvents(events) {
    if (!Array.isArray(events)) return false
    if (!eventPrefix) eventPrefix = Math.random().toString(36).slice(2, 8) || 'e'
    let added = false
    for (const ev of events) {
      if (!ev || typeof ev !== 'object') continue
      eventCounter++
      if (myEvents.add({ ...ev, id: `${eventPrefix}${eventCounter}` })) added = true
    }
    return added
  }

  function roomStateMessage(extra = {}) {
    return {
      type: 'room_state',
      roomId,
      courseId: roomCourseId,
      status: roomStatus,
      countdown: countdownSeconds,
      maxPlayers: roomCapacity,
      players: Array.from(players.values()).map(publicPlayer),
      ...(resilient ? { hostSlot: mySlot, hostPlayerId: myPlayerId } : {}),
      ...extra,
    }
  }

  /** Hand every payload that a player in the room uses to Elm, once. */
  function deliverVehicles() {
    if (!ports?.multiplayerVehicleLoaded) return
    for (const p of players.values()) {
      const id = p.vehicleId
      if (!id || deliveredToElm.has(id) || !exchange.has(id)) continue
      deliveredToElm.add(id)
      ports.multiplayerVehicleLoaded.send({ id, payload: exchange.get(id) })
    }
  }

  function emitRoomState() {
    // A takeover not yet admitted by the signalling: Elm keeps seeing this
    // page as a player until it is (or rejoins as one).
    if (connState === 'migrating') {
      emitConnection()
      return
    }
    deliverVehicles()
    if (!ports?.multiplayerRoomStateChanged) return
    const playerList = Array.from(players.values()).map((p) => {
      const pub = publicPlayer(p)
      return {
        slot: pub.slot,
        id: pub.id,
        name: pub.name,
        vehicleId: pub.vehicleId,
        vehicleReady: pub.vehicleReady,
        vehicleLoaded: pub.vehicleId ? exchange.has(pub.vehicleId) : false,
        position: pub.pos,
        rotation: pub.rot,
        speed: pub.speed,
        progress: pub.progress,
        finished: pub.finished,
        finishTime: pub.finishTime !== undefined ? pub.finishTime : null,
      }
    })
    const events = freshEvents()

    ports.multiplayerRoomStateChanged.send({
      roomId: roomId || '',
      courseId: roomCourseId,
      role: role || '',
      mySlot: mySlot,
      status: roomStatus,
      countdown: countdownSeconds,
      maxPlayers: roomCapacity,
      players: playerList,
      events,
    })
    const activeCode = roomId ? String(roomId).toUpperCase() : ''
    if (onRoomCodeChanged && activeCode !== lastReportedRoomCode) {
      lastReportedRoomCode = activeCode
      try {
        onRoomCodeChanged(activeCode)
      } catch {
        // ignore callback error
      }
    }
    emitConnection()
  }

  function broadcastRoomState() {
    if (broadcaster) {
      try {
        broadcaster.push(roomStateMessage())
      } catch {
        // Ignore send errors
      }
    }
    emitRoomState()
  }

  // ── Resilient: identity, storage, connection state ───────────────────────

  function storageGet(key) {
    try {
      return storage ? storage.getItem(key) : null
    } catch {
      return null
    }
  }

  function storageSet(key, value) {
    try {
      storage?.setItem(key, value)
    } catch {
      // full or blocked: the room just is not resumable
    }
  }

  function storageRemove(key) {
    try {
      storage?.removeItem(key)
    } catch {
      // ignore
    }
  }

  function dropSavedSessions() {
    if (!storage) return
    try {
      const keys = []
      for (let i = 0; i < storage.length; i++) {
        const k = storage.key(i)
        if (k && k.startsWith(SESSION_PREFIX)) keys.push(k)
      }
      for (const k of keys) storage.removeItem(k)
    } catch {
      // ignore
    }
  }

  function setPlayerId(id) {
    const old = myPlayerId
    myPlayerId = id
    storageSet(PLAYER_ID_KEY, id)
    if (old && role === 'host') {
      const me = players.get(mySlot)
      if (me && me.playerId === old) {
        me.playerId = id
        me.id = id
        playerSlots.delete(old)
        playerSlots.set(id, mySlot)
      }
    }
  }

  /** Run `fn` once this tab knows its player id (see the duplicate check). */
  function withIdentity(fn) {
    if (identitySettled) {
      fn()
      return
    }
    const mySession = session
    identityQueue.push(() => {
      if (session === mySession) fn()
    })
  }

  if (resilient) {
    const saved = storageGet(PLAYER_ID_KEY)
    setPlayerId(validPlayerId(saved) ? saved : randomId())
    const savedTab = storageGet(TAB_ID_KEY)
    if (validPlayerId(savedTab)) tabId = savedTab
    else storageSet(TAB_ID_KEY, tabId)
    const BC = options.BroadcastChannel !== undefined ? options.BroadcastChannel : globalThis.BroadcastChannel
    if (BC) {
      // A duplicated tab copies sessionStorage, player id and saved room
      // included: ask whether a live tab already is this player.
      let channel = null
      try {
        channel = new BC(TAB_CHANNEL)
      } catch {
        channel = null
      }
      if (channel) {
        identitySettled = false
        let duplicate = false
        channel.onmessage = (e) => {
          const d = e?.data
          if (!d || d.playerId !== myPlayerId) return
          if (d.type === 'who' && identitySettled) channel.postMessage({ type: 'here', playerId: myPlayerId })
          else if (d.type === 'here' && !identitySettled) duplicate = true
        }
        channel.postMessage({ type: 'who', playerId: myPlayerId })
        timers.setTimeout(() => {
          if (duplicate) {
            log('duplicate tab: new player id')
            setPlayerId(randomId())
            tabId = randomId(8)
            storageSet(TAB_ID_KEY, tabId)
            dropSavedSessions()
          }
          identitySettled = true
          for (const fn of identityQueue.splice(0)) fn()
        }, MP_TIMING.DUPLICATE_PROBE_MS)
      }
    }
  }

  function graceFor(reason) {
    if (reason === 'leave') return MP_TIMING.GRACE_LEAVE_MS
    if (reason === 'reload') return MP_TIMING.GRACE_RELOAD_MS
    return MP_TIMING.GRACE_UNEXPLAINED_MS
  }

  function hostRecord() {
    for (const p of players.values()) if (p.slot === hostSlot) return p
    return null
  }

  /** What `multiplayerConnectionChanged` carries (see `Game.Multiplayer.Connection`). */
  function connectionMessage() {
    const t = now()
    const showNotice = notice && t < noticeUntil
    return {
      roomId: roomId || '',
      role: role || '',
      state: roomId ? connState : 'none',
      hostSlot: role === 'host' ? mySlot : hostSlot,
      hostName: (role === 'host' ? myName : hostRecord()?.name) || '',
      deadlineMs: connState === 'host_lost' || connState === 'migrating' ? connDeadline : null,
      seats: Array.from(players.values())
        .sort((a, b) => a.slot - b.slot)
        .map((p) => ({ slot: p.slot, name: p.name || `Player ${p.slot}`, connected: p.connected !== false })),
      change: showNotice ? notice : '',
      changeName: showNotice ? noticeName : '',
    }
  }

  function emitConnection() {
    if (!resilient) return
    const msg = connectionMessage()
    const key = JSON.stringify(msg)
    if (key === lastConnectionKey) return
    lastConnectionKey = key
    ports?.multiplayerConnectionChanged?.send(msg)
  }

  function setConn(state, deadline = null) {
    connState = state
    connDeadline = deadline
    emitConnection()
  }

  function announce(kind, name = '') {
    notice = kind
    noticeName = name
    noticeUntil = now() + MP_TIMING.NOTICE_MS
    emitConnection()
  }

  function sessionKey(id) {
    return SESSION_PREFIX + String(id || '').toUpperCase()
  }

  function saveSession() {
    if (!resilient || !roomId || !role) return
    lastSave = now()
    const record = {
      v: 1,
      roomId,
      role,
      playerId: myPlayerId,
      name: myName,
      courseId: roomCourseId,
      capacity: roomCapacity,
      status: roomStatus,
      countdown: countdownSeconds,
      mySlot,
      players: role === 'host'
        ? Array.from(players.values()).map((p) => ({
            slot: p.slot,
            playerId: p.playerId || '',
            name: p.name,
            vehicleId: p.vehicleId || '',
            vehicleReady: Boolean(p.vehicleReady),
            pos: p.pos,
            rot: p.rot,
            speed: p.speed,
            progress: p.progress,
            finished: Boolean(p.finished),
            finishTime: p.finishTime,
          }))
        : [],
      savedAt: lastSave,
    }
    storageSet(sessionKey(roomId), JSON.stringify(record))
  }

  function loadSession(id) {
    const raw = storageGet(sessionKey(id))
    if (!raw) return null
    try {
      const rec = JSON.parse(raw)
      if (!rec || typeof rec !== 'object' || rec.roomId !== String(id).toUpperCase()) return null
      if (!(now() - Number(rec.savedAt) < MP_TIMING.SESSION_MAX_AGE_MS)) return null
      if (rec.playerId !== myPlayerId) return null
      return rec
    } catch {
      return null
    }
  }

  /** The name this tab last played under (for the `#room=` auto-join). */
  function savedName() {
    return resilient ? storageGet(NAME_KEY) || '' : ''
  }

  function rememberName(name) {
    if (resilient && name) storageSet(NAME_KEY, name)
  }

  function startMonitor() {
    if (!resilient || monitorTimer) return
    monitorTimer = timers.setInterval(monitor, MP_TIMING.MONITOR_MS)
  }

  function stopTimers() {
    for (const id of purgeTimers.values()) timers.clearTimeout(id)
    purgeTimers.clear()
    if (pingTimer) timers.clearInterval(pingTimer)
    pingTimer = null
    if (monitorTimer) timers.clearInterval(monitorTimer)
    monitorTimer = null
    if (resumeTimer) timers.clearTimeout(resumeTimer)
    resumeTimer = null
    if (takeoverTimer) timers.clearTimeout(takeoverTimer)
    takeoverTimer = null
    if (orphanTimer) timers.clearTimeout(orphanTimer)
    orphanTimer = null
  }

  function monitor() {
    const t = now()
    // Only a resilient host (it names itself in room states) pings; an older
    // host may stay quiet in its lobby for long.
    if (role === 'player' && connState === 'connected' && hostPlayerId && t - lastHostMsgAt > MP_TIMING.HOST_SILENCE_MS) {
      hostLost('unexplained')
    }
    if (connState === 'host_lost' && connDeadline && t > connDeadline) {
      // Past the deadline the banner shows no 0:00, only the waiting.
      setConn('host_lost', null)
    }
    if (notice && t >= noticeUntil) {
      notice = ''
      noticeName = ''
      emitConnection()
    }
    if (t - lastSave >= MP_TIMING.SESSION_SAVE_MS) saveSession()
    if (role === 'player' && viewer && joinSent && t - lastGuestPing >= MP_TIMING.HOST_PING_MS) {
      // Lets the host tell a live tab from a dead one (older hosts ignore it).
      lastGuestPing = t
      try { viewer.sendMessage({ type: 'ping' }) } catch {}
    }
    // A host whose signalling has been failing for a while, whose room has
    // (or had) other players and none left on its channels, was most likely
    // replaced: become a guest of the room (never closing it). If nobody
    // hosts after all, it takes the room back (see becomeGuest). A lobby
    // host that never had a guest just keeps reconnecting. (Not "guests
    // connected when it dropped": a frozen host may see its channels close
    // before its signalling does.)
    if (
      role === 'host' && broadcaster && hostDisconnectedAt && (everHadGuest || players.size > 1) &&
      t - hostDisconnectedAt > MP_TIMING.DEMOTE_AFTER_MS &&
      (broadcaster.openChannelCount?.() ?? 0) === 0
    ) {
      log('host superseded: joining as a player')
      becomeGuest()
    }
  }

  /** Guest: the host went quiet, closed its channel or the room, or said it is leaving. */
  function hostLost(reason, successor = '') {
    if (!resilient || role !== 'player') return
    if (connState !== 'connected') return
    lostReason = reason
    lostAt = now()
    successorId = validPlayerId(successor) ? successor : ''
    log('host lost', reason)
    setConn('host_lost', lostAt + graceFor(reason))
    scheduleElection()
  }

  // ── Resilient: host migration ─────────────────────────────────────────────

  /**
   * Who takes a lost host's room over, in order: the successor the host
   * named, then the connected players of the last room state by seat. Every
   * guest computes the same list from the same room state.
   */
  function electionOrder(snap, successor) {
    if (!snap || !Array.isArray(snap.players)) return []
    const host = Number.isInteger(snap.hostSlot) ? snap.hostSlot : 1
    const ids = snap.players
      .filter((p) => p && p.slot !== host && p.connected !== false && validPlayerId(p.playerId) && !p.playerId.startsWith('v:'))
      .sort((a, b) => a.slot - b.slot)
      .map((p) => p.playerId)
    if (successor && ids.includes(successor)) return [successor, ...ids.filter((id) => id !== successor)]
    return ids
  }

  /** The n-th in line tries at the end of the grace plus n staggers; a named successor at once. */
  function scheduleElection() {
    if (takeoverTimer) timers.clearTimeout(takeoverTimer)
    takeoverTimer = null
    const snap = lastRoomSnapshot
    const order = electionOrder(snap, successorId)
    const rank = order.indexOf(myPlayerId)
    if (rank < 0) return
    const named = Boolean(successorId) && order[0] === successorId && rank === 0
    const at = named ? lostAt : lostAt + graceFor(lostReason) + rank * MP_TIMING.CANDIDATE_STAGGER_MS
    // The banner counts down to this page's own turn.
    if (connState === 'host_lost' && !named) setConn('host_lost', at)
    takeoverTimer = timers.setTimeout(() => {
      takeoverTimer = null
      // An offer or room state came meanwhile: the host is back, or another took over.
      if (role !== 'player' || connState !== 'host_lost') return
      promoteToHost(snap, { retryUntil: named ? lostAt + MP_TIMING.SUCCESSOR_WINDOW_MS : 0 })
    }, Math.max(0, at - now()))
  }

  /** The room as this host holds it, for a host that becomes a guest. */
  function hostSnapshot() {
    return roomStateMessage()
  }

  /**
   * Take the room over from `snap` (the last room state): keep this page's
   * seat, the course, capacity and status (a countdown restarts from 3), the
   * other players' seats until they rejoin, and the vehicles already loaded.
   */
  function promoteToHost(snap, { retryUntil = 0, keepDeadline = true, attempt = 0 } = {}) {
    if (!snap || !roomId) return
    const slot = snap.players?.find((p) => p && p.playerId === myPlayerId)?.slot || mySlot
    if (!slot) return
    const deadline = keepDeadline ? connDeadline : null
    if (viewer) {
      const v = viewer
      viewer = null
      try { v.stop() } catch {}
    }
    session++
    const mySession = session
    log('taking over', roomId, 'in slot', slot)
    const mine = snap.players.find((p) => p && p.slot === slot) || {}
    role = 'host'
    mySlot = slot
    roomCourseId = typeof snap.courseId === 'string' ? snap.courseId : roomCourseId
    roomCapacity = clampCapacity(snap.maxPlayers ?? roomCapacity)
    hostSlot = slot
    hostPlayerId = myPlayerId
    players.clear()
    viewerSlotMap.clear()
    viewerLastMsg.clear()
    playerSlots.clear()
    eventLogs.clear()
    for (const id of purgeTimers.values()) timers.clearTimeout(id)
    purgeTimers.clear()
    exchange.forgetPeer(HOST_PEER)
    joinSent = false
    lastTelemetryKey = ''
    players.set(slot, {
      slot,
      id: myPlayerId,
      playerId: myPlayerId,
      name: myName,
      vehicleId: myVehicleId,
      vehicleReady: Boolean(myVehicleId),
      pos: mine.pos || [0, 0, 0],
      rot: mine.rot || [0, 0, 0],
      speed: Number(mine.speed) || 0,
      progress: Number(mine.progress) || 0,
      finished: Boolean(mine.finished),
      finishTime: mine.finishTime ?? undefined,
    })
    playerSlots.set(myPlayerId, slot)
    // A host that left on purpose does not come back: no seat kept for it.
    const leftOnPurpose = lostReason === 'leave'
    const others = snap.players.filter((p) => !(leftOnPurpose && p && p.slot === snap.hostSlot))
    restoreRoom({ players: others, status: snap.status || 'lobby', countdown: snap.countdown })
    if (roomStatus === 'countdown') countdownSeconds = 3
    setConn('migrating', deadline)
    openBroadcaster(mySession, {
      takeover: true,
      onFail: (b) => {
        try { b.stop({ notifyRoom: false }) } catch {}
        if (broadcaster === b) broadcaster = null
        if (retryUntil && now() < retryUntil) {
          takeoverTimer = timers.setTimeout(() => {
            takeoverTimer = null
            if (session === mySession) promoteToHost(snap, { retryUntil, keepDeadline, attempt })
          }, MP_TIMING.SUCCESSOR_RETRY_MS)
          return
        }
        log('takeover refused: waiting as a player')
        rejoinWaiting(snap, deadline, attempt)
      },
    })
  }

  /**
   * A refused takeover: join the room again and wait for whoever won it.
   * If no host turns up, try again later (backing off, at most
   * `MAX_TAKEOVER_RETRIES` times), but never while an offer to this page is
   * still being connected (a slow TURN path), which a retry would cut.
   */
  function rejoinWaiting(snap, deadline, attempt = 0) {
    const keep = { lostAt, lostReason, hostPlayerId: snap.hostPlayerId || hostPlayerId }
    const slot = snap.players?.find((p) => p && p.playerId === myPlayerId)?.slot || 0
    joinRoom(roomId, myName, myVehicleId ? exchange.get(myVehicleId) || '' : '', { lastSlot: slot, keepPayloads: true })
    lastRoomSnapshot = snap
    lostAt = keep.lostAt
    lostReason = keep.lostReason
    hostPlayerId = keep.hostPlayerId
    setConn('host_lost', deadline)
    scheduleRetakeover(snap, attempt)
  }

  function scheduleRetakeover(snap, attempt) {
    if (attempt >= MP_TIMING.MAX_TAKEOVER_RETRIES) {
      log('giving up on taking the room over')
      return
    }
    const n = Math.max(1, electionOrder(snap, '').length)
    const mySession = session
    takeoverTimer = timers.setTimeout(() => {
      takeoverTimer = null
      if (session !== mySession || role !== 'player' || connState !== 'host_lost') return
      // A host is reaching this page (offer accepted, channel opening).
      const pcState = viewer?.pc?.connectionState
      if (viewer && (viewer.dc?.readyState === 'connecting' || pcState === 'new' || pcState === 'connecting')) {
        scheduleRetakeover(snap, attempt + 1)
        return
      }
      promoteToHost(snap, { attempt: attempt + 1 })
    }, n * MP_TIMING.CANDIDATE_STAGGER_MS * 2 ** attempt)
  }

  /** Guest: a message from a host; it is (back) in touch. */
  function hostAlive() {
    lastHostMsgAt = now()
    if (connState !== 'connected') {
      lostReason = ''
      setConn('connected')
    }
  }

  function onPageHide() {
    if (!roomId) return
    if (role === 'host' && broadcaster) {
      try {
        broadcaster.broadcast?.({ type: 'host_leaving', reason: 'reload' })
      } catch {}
    }
    saveSession()
  }

  function onPageShow(e) {
    // Back from the bfcache: the connections are gone, resume the room.
    if (!e?.persisted || !roomId) return
    const rid = roomId
    const name = myName
    const vehicle = myVehicleId ? exchange.get(myVehicleId) || '' : ''
    saveSession()
    cleanup({ notifyRoom: false })
    resumeOrJoin(rid, name, vehicle)
  }

  if (resilient) {
    const win = options.window !== undefined ? options.window : (typeof window !== 'undefined' ? window : null)
    win?.addEventListener?.('pagehide', onPageHide)
    win?.addEventListener?.('pageshow', onPageShow)
  }

  // ── Host ──────────────────────────────────────────────────────────────────

  function startHost(requestedRoomId, courseId, hostName, hostVehicle, capacity, resume = null) {
    cleanup()
    const mySession = session
    role = 'host'
    roomId = requestedRoomId || randomRoomId(6)
    roomCourseId = typeof courseId === 'string' ? courseId : ''
    lastRoomId = roomId
    roomCapacity = clampCapacity(capacity ?? DEFAULT_CAPACITY)
    mySlot = resume && Number.isInteger(resume.mySlot) && resume.mySlot > 0 ? resume.mySlot : 1
    myName = hostName || 'Host'
    roomStatus = 'lobby'
    rememberName(myName)

    // Slot 1 is always the Host (a resumed host keeps the seat it had)
    players.set(mySlot, {
      slot: mySlot,
      id: resilient ? myPlayerId : 'host',
      playerId: resilient ? myPlayerId : undefined,
      name: myName,
      vehicleId: '',
      vehicleReady: false,
      pos: [0, 0, 0],
      rot: [0, 0, 0],
      speed: 0,
      progress: 0,
      finished: false,
    })
    if (resilient) {
      playerSlots.set(myPlayerId, mySlot)
      hostSlot = mySlot
      hostPlayerId = myPlayerId
      if (resume) restoreRoom(resume)
    }
    setLocalVehicle(hostVehicle).then((id) => {
      if (session !== mySession) return
      const me = players.get(mySlot)
      if (me) {
        me.vehicleId = id
        me.vehicleReady = Boolean(id)
      }
      broadcastRoomState()
    })

    if (resilient) {
      startMonitor()
      setConn(resume ? 'reconnecting' : 'connecting')
    }
    openBroadcaster(mySession, { resumeStartedAt: resume ? now() : 0 })
  }

  /** Resumed or handed-over room: the other players wait for their rejoin. */
  function restoreRoom(rec) {
    if (typeof rec.status === 'string') roomStatus = rec.status
    if (Number.isFinite(rec.countdown)) countdownSeconds = rec.countdown
    const t = now()
    for (const p of Array.isArray(rec.players) ? rec.players : []) {
      if (!p || !Number.isInteger(p.slot) || p.slot < 1 || p.slot > roomCapacity) continue
      if (p.slot === mySlot || p.playerId === myPlayerId) continue
      const record = {
        slot: p.slot,
        id: p.playerId || `slot${p.slot}`,
        playerId: p.playerId || '',
        name: p.name || `Player ${p.slot}`,
        vehicleId: p.vehicleId || '',
        vehicleReady: Boolean(p.vehicleId) && exchange.has(p.vehicleId),
        pos: p.pos || [0, 0, 0],
        rot: p.rot || [0, 0, 0],
        speed: Number(p.speed) || 0,
        progress: Number(p.progress) || 0,
        finished: Boolean(p.finished),
        finishTime: p.finishTime,
        connected: false,
        leftAt: t,
      }
      players.set(p.slot, record)
      if (record.playerId) playerSlots.set(record.playerId, p.slot)
      schedulePurge(p.slot, record.playerId)
    }
  }

  function openBroadcaster(mySession, { resumeStartedAt = 0, takeover = false, onFail = null } = {}) {
    const b = new BroadcasterClass(signalingUrl, {
      roomId,
      onViewers: () => {},
      onParticipantMessage: (viewerId, msg) => {
        if (broadcaster === b) handleViewerMessage(viewerId, msg)
      },
      onParticipantLeave: (viewerId) => {
        if (broadcaster === b) handleViewerLeave(viewerId)
      },
      onError: (err) => {
        if (broadcaster === b) reportError(err?.message || err)
      },
      ...(resilient
        ? {
            reconnect: true,
            closeOnUnload: false,
            takeover: true,
            onStatus: (status) => {
              if (broadcaster !== b || session !== mySession) return
              if (status === 'reconnecting') {
                if (!hostDisconnectedAt) hostDisconnectedAt = now()
                setConn('reconnecting')
              } else if (status === 'live') {
                hostDisconnectedAt = 0
                setConn('connected')
              }
            },
            ...transportTimers,
          }
        : {}),
    })
    broadcaster = b

    b.start().then(() => {
      // Left (or hosting another room) before signalling was up: say nothing,
      // or Elm would hear of a room it is no longer in.
      if (session !== mySession) return
      if (resilient) {
        hostDisconnectedAt = 0
        setConn('connected')
        if (takeover) {
          log('took over', roomId)
          announce('became_host')
          broadcastRoomState()
        }
        if (!pingTimer) {
          pingTimer = timers.setInterval(() => {
            try {
              broadcaster?.broadcast?.({ type: 'ping' })
            } catch {}
          }, MP_TIMING.HOST_PING_MS)
        }
        if (roomStatus === 'countdown') startCountdown()
        saveSession()
      }
      emitRoomState()
    }).catch((err) => {
      if (session !== mySession) return
      if (onFail) {
        onFail(b, err)
        return
      }
      if (resilient && resumeStartedAt) {
        // Most likely the old socket of this very host is still open, or
        // another player took the room over: try again, then join as a guest.
        try { b.stop({ notifyRoom: false }) } catch {}
        if (broadcaster === b) broadcaster = null
        const elapsed = now() - resumeStartedAt
        if (elapsed < MP_TIMING.HOST_RESUME_WINDOW_MS) {
          const delays = MP_TIMING.HOST_RESUME_RETRY_MS
          const attempt = (b.resumeAttempt || 0)
          const delay = delays[Math.min(attempt, delays.length - 1)]
          resumeTimer = timers.setTimeout(() => {
            resumeTimer = null
            if (session !== mySession) return
            openBroadcaster(mySession, { resumeStartedAt })
            if (broadcaster) broadcaster.resumeAttempt = attempt + 1
          }, delay)
          return
        }
        log('resume failed: joining as a player')
        becomeGuest()
        return
      }
      reportError(err?.message || 'Could not start host session')
    })
  }

  /**
   * A host that cannot hold its room any longer joins it as a player,
   * keeping its seat, without closing the room. If no host answers within
   * `GRACE_UNEXPLAINED_MS` (it was alone, or its old socket still blocks the
   * room), it takes the room back.
   */
  function becomeGuest() {
    const rid = roomId
    const name = myName
    const slot = mySlot
    const vehicle = myVehicleId ? exchange.get(myVehicleId) || '' : ''
    const snap = hostSnapshot()
    if (broadcaster) {
      const b = broadcaster
      broadcaster = null
      try { b.stop({ notifyRoom: false }) } catch {}
    }
    joinRoom(rid, name, vehicle, { lastSlot: slot, keepPayloads: true })
    pendingRejoinNotice = true
    const mySession = session
    orphanTimer = timers.setTimeout(() => {
      orphanTimer = null
      if (session !== mySession || role !== 'player' || connState === 'connected') return
      pendingRejoinNotice = false
      promoteToHost(snap, { keepDeadline: false })
    }, MP_TIMING.GRACE_UNEXPLAINED_MS)
  }

  function schedulePurge(slot, playerId) {
    const old = purgeTimers.get(slot)
    if (old) timers.clearTimeout(old)
    purgeTimers.set(slot, timers.setTimeout(() => {
      purgeTimers.delete(slot)
      const r = players.get(slot)
      if (!r || r.connected !== false || (r.playerId || '') !== (playerId || '')) return
      players.delete(slot)
      eventLogs.delete(slot)
      if (playerId && playerSlots.get(playerId) === slot) playerSlots.delete(playerId)
      broadcastRoomState()
    }, MP_TIMING.RECONNECT_GRACE_MS))
  }

  function allocateSlot(viewerId) {
    let assignedSlot = viewerSlotMap.get(viewerId)
    if (!assignedSlot) {
      // The host's own seat is taken, whichever it is; so are dropped seats
      // kept for their players' return.
      for (let s = 1; s <= roomCapacity; s++) {
        if (!players.has(s)) {
          assignedSlot = s
          break
        }
      }
    }
    return assignedSlot
  }

  /** Point a player record at a vehicle id and fetch the payload if needed. */
  function assignVehicle(viewerId, record, id) {
    record.vehicleId = id || ''
    record.vehicleReady = Boolean(id) && exchange.has(id)
    if (id && !exchange.has(id)) exchange.request(id, viewerId)
  }

  /**
   * Resilient host: the seat of a joining player, by its player id (its own
   * seat back), else the seat it asks for (`lastSlot`) if free, else any.
   */
  /** A guest's channel counts as live if it sent anything this recently (guests ping every HOST_PING_MS). */
  const GUEST_LIVE_MS = MP_TIMING.HOST_PING_MS + 1000

  /**
   * The seat of `pid` is held by another open channel of the same tab id:
   * a reload whose old channel has not closed yet, or (when the
   * BroadcastChannel check failed) a second tab with the very same ids.
   * Returns the holder's viewer id, or ''.
   */
  function sameTabHolder(viewerId, msg) {
    if (!validPlayerId(msg.playerId)) return ''
    const held = playerSlots.get(msg.playerId)
    const holder = held ? players.get(held) : null
    if (!holder || holder.playerId !== msg.playerId || holder.connected === false) return ''
    if (!holder.viewerId || holder.viewerId === viewerId || holder.tabId !== msg.tabId) return ''
    if (broadcaster?.dcs?.get?.(holder.viewerId)?.readyState !== 'open') return ''
    return holder.viewerId
  }

  function seatFor(viewerId, msg, forceFresh = false) {
    let pid = validPlayerId(msg.playerId) ? msg.playerId : ''
    let assignedPlayerId = ''
    if (pid && forceFresh) {
      pid = randomId()
      assignedPlayerId = pid
    } else if (pid) {
      const heldSlot = playerSlots.get(pid)
      const holder = heldSlot ? players.get(heldSlot) : null
      // A duplicated tab claims an id that is live elsewhere: give it its own.
      const claimsHost = pid === myPlayerId
      const heldElsewhere = holder && holder.playerId === pid && holder.connected !== false &&
        holder.viewerId && holder.viewerId !== viewerId && holder.tabId !== msg.tabId &&
        broadcaster?.dcs?.get?.(holder.viewerId)?.readyState === 'open'
      if (claimsHost || heldElsewhere) {
        pid = randomId()
        assignedPlayerId = pid
      }
    } else {
      pid = `v:${viewerId}`
    }
    let slot = viewerSlotMap.get(viewerId)
    if (!slot) {
      const held = playerSlots.get(pid)
      if (held && (players.get(held)?.playerId || pid) === pid) slot = held
    }
    const wanted = Number(msg.lastSlot)
    if (!slot && Number.isInteger(wanted) && wanted >= 1 && wanted <= roomCapacity) {
      const r = players.get(wanted)
      if (!r || r.playerId === pid) slot = wanted
    }
    if (!slot) slot = allocateSlot(viewerId)
    return { slot, pid, assignedPlayerId }
  }

  async function handleJoin(viewerId, msg, sameTab = null) {
    const mySession = session
    let forceFresh = false
    if (resilient) {
      const old = sameTabHolder(viewerId, msg)
      if (old) {
        const last = viewerLastMsg.get(old) || 0
        if (sameTab && last > sameTab.since) {
          // The other channel is still talking: a second live tab, not a reload.
          forceFresh = true
        } else if (!sameTab && now() - last < GUEST_LIVE_MS) {
          // Cannot tell yet: wait for the old channel's next ping (or silence).
          timers.setTimeout(() => {
            if (session === mySession) handleJoin(viewerId, msg, { since: last })
          }, last + GUEST_LIVE_MS - now())
          return
        }
      }
    }
    const seat = resilient ? seatFor(viewerId, msg, forceFresh) : { slot: allocateSlot(viewerId) }
    const assignedSlot = seat.slot
    if (!assignedSlot) {
      // Room full: tell this viewer, so it does not wait in the lobby forever.
      send(viewerId, { type: 'error', message: `This room is full (${roomCapacity} players).` })
      return
    }
    const isNew = !viewerSlotMap.has(viewerId)
    viewerSlotMap.set(viewerId, assignedSlot)
    const existing = players.get(assignedSlot)
    const record = (existing && (!resilient || existing.playerId === seat.pid || existing.viewerId === viewerId)) ? existing : {
      slot: assignedSlot,
      id: resilient ? seat.pid : viewerId,
      pos: [0, 0, 0],
      rot: [0, 0, 0],
      speed: 0,
      progress: 0,
      finished: false,
    }
    record.name = msg.name || record.name || `Player ${assignedSlot}`
    if (resilient) {
      // An older viewer of the same player (a reconnect, or a reload whose
      // old channel still looks open) no longer speaks for it: drop it.
      if (record.viewerId && record.viewerId !== viewerId && viewerSlotMap.get(record.viewerId) === assignedSlot) {
        const old = record.viewerId
        viewerSlotMap.delete(old)
        exchange.forgetPeer(old)
        try { broadcaster?.dropViewer?.(old) } catch {}
      }
      record.id = seat.pid
      record.playerId = seat.pid
      record.viewerId = viewerId
      record.tabId = typeof msg.tabId === 'string' ? msg.tabId : ''
      record.connected = true
      delete record.leftAt
      const purge = purgeTimers.get(assignedSlot)
      if (purge) {
        timers.clearTimeout(purge)
        purgeTimers.delete(assignedSlot)
      }
      playerSlots.set(seat.pid, assignedSlot)
    }
    players.set(assignedSlot, record)

    let id = typeof msg.vehicleId === 'string' ? msg.vehicleId : ''
    const inline = typeof msg.vehicle === 'string' ? msg.vehicle : (typeof msg.vehicleHash === 'string' ? msg.vehicleHash : '')
    if (inline) {
      // The joiner's payload rides along once with its first join; an older
      // peer sends it as `vehicleHash`. Either way it is stored by its id.
      const computed = await vehicleIdFor(inline, { subtle: options.subtle })
      if (session !== mySession) return
      if (!exchange.has(computed) && !exchange.store(computed, inline, viewerId)) {
        send(viewerId, {
          type: 'vehicle_error',
          id: computed,
          message: `That model has too many parts to share; at most ${exchange.maxParts} are allowed.`,
        })
        id = ''
      } else {
        id = computed
        // The joiner already has its own payload: never send it back.
        exchange.markSent(viewerId, id)
      }
    } else if (id) {
      exchange.markSent(viewerId, id)
    }
    assignVehicle(viewerId, record, id)

    if (resilient && assignedSlot !== mySlot) everHadGuest = true
    if (isNew) {
      // Welcome only this viewer with its slot.
      const extra = { targetViewerId: viewerId, assignedSlot }
      if (seat.assignedPlayerId) extra.assignedPlayerId = seat.assignedPlayerId
      send(viewerId, roomStateMessage(extra))
    }
    broadcastRoomState()
  }

  function applyTelemetry(record, msg) {
    record.pos = msg.pos || record.pos
    record.rot = msg.rot || record.rot
    record.speed = msg.speed !== undefined ? msg.speed : record.speed
    record.progress = msg.progress !== undefined ? msg.progress : record.progress
    record.finished = Boolean(msg.finished)
    if (msg.finishTime !== undefined && msg.finishTime !== null) record.finishTime = msg.finishTime
  }

  async function handleTelemetry(viewerId, msg) {
    const slot = viewerSlotMap.get(viewerId)
    if (!slot) return
    const current = players.get(slot) || { slot, id: viewerId }
    applyTelemetry(current, msg)
    storeEvents(slot, msg.events)
    if (msg.name) current.name = msg.name
    players.set(slot, current)
    if (typeof msg.vehicleId === 'string' && msg.vehicleId && msg.vehicleId !== current.vehicleId) {
      exchange.markSent(viewerId, msg.vehicleId)
      assignVehicle(viewerId, current, msg.vehicleId)
    } else if (typeof msg.vehicleHash === 'string' && msg.vehicleHash) {
      // Older peer: inline payload in every telemetry. Hash it once.
      const id = await registerInline(viewerId, msg.vehicleHash)
      if (id && id !== current.vehicleId) {
        exchange.markSent(viewerId, id)
        assignVehicle(viewerId, current, id)
      }
    }

    // Relay updated room state to all peers
    broadcastRoomState()
  }

  function handleViewerMessage(viewerId, msg) {
    if (!msg || typeof msg !== 'object') return
    if (resilient) {
      viewerLastMsg.set(viewerId, now())
      if (msg.type === 'ping') return
    }
    if (exchange.handleMessage(viewerId, msg)) return

    if (msg.type === 'leaving' && resilient) {
      // The player left on purpose: free its seat now, not after the grace.
      const slot = viewerSlotMap.get(viewerId)
      viewerSlotMap.delete(viewerId)
      exchange.forgetPeer(viewerId)
      const record = slot ? players.get(slot) : null
      if (record && record.viewerId === viewerId && slot !== mySlot) {
        players.delete(slot)
        eventLogs.delete(slot)
        if (record.playerId && playerSlots.get(record.playerId) === slot) playerSlots.delete(record.playerId)
        const purge = purgeTimers.get(slot)
        if (purge) {
          timers.clearTimeout(purge)
          purgeTimers.delete(slot)
        }
        broadcastRoomState()
      }
      return
    }

    if (msg.type === 'join') {
      handleJoin(viewerId, msg)
      return
    }

    if (msg.type === 'telemetry') {
      handleTelemetry(viewerId, msg)
      return
    }

    // Older players sent their join and telemetry through
    // `sendParticipantSnapshot`, which relabels them `participant_snapshot`.
    if (msg.type === 'participant_snapshot' && (Array.isArray(msg.pos) || typeof msg.vehicleHash === 'string')) {
      if (!viewerSlotMap.has(viewerId)) {
        handleJoin(viewerId, msg).then(() => {
          if (Array.isArray(msg.pos)) handleTelemetry(viewerId, msg)
        })
      } else {
        handleTelemetry(viewerId, msg)
      }
    }
  }

  function handleViewerLeave(viewerId) {
    exchange.forgetPeer(viewerId)
    legacyInline.delete(viewerId)
    const slot = viewerSlotMap.get(viewerId)
    if (slot && resilient) {
      // Keep the seat for the player's return (see RECONNECT_GRACE_MS).
      viewerSlotMap.delete(viewerId)
      const record = players.get(slot)
      if (!record || record.viewerId !== viewerId) return
      record.connected = false
      record.leftAt = now()
      schedulePurge(slot, record.playerId)
      broadcastRoomState()
      return
    }
    if (slot) {
      viewerSlotMap.delete(viewerId)
      players.delete(slot)
      eventLogs.delete(slot)
      broadcastRoomState()
    }
  }

  // ── Player ────────────────────────────────────────────────────────────────

  function sendJoin() {
    const mySession = session
    myVehicleReady.then((id) => {
      if (session !== mySession || !viewer) return
      const msg = { type: 'join', name: myName, vehicleId: id }
      if (resilient) {
        msg.playerId = myPlayerId
        msg.tabId = tabId
        const slot = mySlot || lastSlotHint
        if (slot) msg.lastSlot = slot
      }
      // The payload rides along once per session; afterwards (a reconnect or
      // a new host) the host asks for it with `need` if it lacks it.
      if (id && !exchange.wasSent(HOST_PEER, id)) msg.vehicle = exchange.get(id)
      if (send(HOST_PEER, msg)) {
        joinSent = true
        if (msg.vehicle) {
          exchange.markSent(HOST_PEER, id)
          exchange.stats.payloadSends.set(HOST_PEER, (exchange.stats.payloadSends.get(HOST_PEER) || 0) + 1)
          log('sent vehicle', id, 'to host with join')
        }
      }
    })
  }

  async function handleHostMessage(msg) {
    if (!msg || typeof msg !== 'object') return
    if (resilient && role === 'player') {
      if (msg.type === 'host_leaving') {
        hostLost(msg.reason === 'leave' || msg.reason === 'reload' ? msg.reason : 'unexplained', msg.successor)
        return
      }
      hostAlive()
      if (msg.type === 'ping') return
    }
    if (exchange.handleMessage(HOST_PEER, msg)) return

    if (msg.type === 'error' && msg.message) {
      reportError(msg.message)
      return
    }

    if (msg.type !== 'room_state') return
    const mySession = session
    if (typeof msg.courseId === 'string') roomCourseId = msg.courseId
    if (msg.assignedSlot && msg.targetViewerId) {
      mySlot = msg.assignedSlot
      if (resilient && validPlayerId(msg.assignedPlayerId)) setPlayerId(msg.assignedPlayerId)
    }
    if (resilient) {
      const nextHostSlot = Number.isInteger(msg.hostSlot) ? msg.hostSlot : 1
      const nextHostId = typeof msg.hostPlayerId === 'string' ? msg.hostPlayerId : ''
      const changed = hostPlayerId && nextHostId && nextHostId !== hostPlayerId
      if (msg.type === 'room_state' && Array.isArray(msg.players)) lastRoomSnapshot = msg
      hostSlot = nextHostSlot
      hostPlayerId = nextHostId
      const hostName = Array.isArray(msg.players) ? msg.players.find((p) => p && p.slot === nextHostSlot)?.name || '' : ''
      if (pendingRejoinNotice) {
        pendingRejoinNotice = false
        announce('rejoined_as_player', hostName)
      } else if (changed) {
        announce('host_changed', hostName)
      }
    }
    roomStatus = msg.status || roomStatus
    countdownSeconds = msg.countdown !== undefined ? msg.countdown : countdownSeconds
    if (Array.isArray(msg.players)) {
      const next = []
      for (const p of msg.players) {
        if (!p || typeof p !== 'object') continue
        const record = { ...p }
        record.events = Array.isArray(p.events) ? p.events.slice(-MAX_EVENTS).map(cleanEvent).filter(Boolean) : []
        if (!record.vehicleId && typeof p.vehicleHash === 'string' && p.vehicleHash) {
          // Older host: inline payloads in room_state.
          record.vehicleId = await registerInline(`slot${p.slot}`, p.vehicleHash)
          record.vehicleReady = Boolean(record.vehicleId)
          if (session !== mySession) return
        }
        delete record.vehicleHash
        next.push(record)
      }
      players.clear()
      for (const p of next) players.set(p.slot, p)
      for (const p of next) {
        const id = p.vehicleId
        if (!id || exchange.has(id)) continue
        // Only ask once the host holds it (an older host sends no flag).
        if (p.vehicleReady === false) continue
        exchange.request(id, HOST_PEER)
      }
    }
    emitRoomState()
  }

  function joinRoom(targetRoomId, playerName, vehicle, { lastSlot = 0, keepPayloads = false } = {}) {
    cleanup({ keepPayloads })
    role = 'player'
    roomId = (targetRoomId || '').toUpperCase()
    lastRoomId = roomId
    mySlot = 0 // unknown until the host's welcome
    myName = playerName || 'Player'
    roomStatus = 'lobby'
    setLocalVehicle(vehicle)
    if (resilient) {
      lastSlotHint = Number.isInteger(lastSlot) ? lastSlot : 0
      rememberName(myName)
      hostPlayerId = ''
      startMonitor()
      setConn('connecting')
    }
    openViewer()
  }

  function openViewer() {
    const v = new ViewerClass(signalingUrl, roomId, {
      onSnapshot: (msg) => {
        if (viewer === v) handleHostMessage(msg)
      },
      ...(resilient
        ? {
            reconnectOnClosed: true,
            onChannelClose: () => {
              if (viewer === v) hostLost('unexplained')
            },
            onStatus: (status) => {
              if (viewer === v && status === 'closed') hostLost('leave')
            },
            ...transportTimers,
          }
        : {}),
      onChannelOpen: () => {
        // A new connection: the host may be a new one, so it may ask again.
        exchange.forgetPeer(HOST_PEER)
        if (joinSent) {
          // Our payload went out with the first join of this session.
          if (myVehicleId) exchange.markSent(HOST_PEER, myVehicleId)
        }
        sendJoin()
      },
      onError: (err) => {
        if (viewer === v) reportError(err?.message || err)
      },
    })
    viewer = v

    v.start().catch((err) => {
      reportError(err?.message || 'Could not connect to room')
    })
  }

  /**
   * Resilient: open `targetRoomId` as this tab last had it. Already in that
   * room (as host or player): only the vehicle changes (when one is given).
   * A host's own room saved moments ago (a reload): host it again. Otherwise
   * join it, asking for the seat this tab had. Not resilient: `joinRoom`.
   */
  function resumeOrJoin(targetRoomId, playerName, vehicle) {
    const rid = String(targetRoomId || '').toUpperCase()
    if (!resilient) {
      if (role === 'player' && viewer && rid === roomId) setVehicle(vehicle)
      else joinRoom(rid, playerName, vehicle)
      return
    }
    withIdentity(() => {
      if (role && rid === roomId) {
        if (vehicle) setVehicle(vehicle)
        return
      }
      const rec = loadSession(rid)
      const name = rec?.name || playerName
      const payload = vehicle || (rec ? storageGet(VEHICLE_KEY) || '' : '')
      if (rec && rec.role === 'host') {
        log('resuming host of', rid)
        startHost(rid, rec.courseId, name, payload, rec.capacity, rec)
      } else {
        joinRoom(rid, name, payload, { lastSlot: rec ? Number(rec.mySlot) || 0 : 0 })
      }
    })
  }

  /** Change the local vehicle while in a room (or before joining). */
  function setVehicle(payload) {
    const mySession = session
    const text = typeof payload === 'string' ? payload : ''
    setLocalVehicle(text).then((id) => {
      if (session !== mySession) return
      if (role === 'host') {
        const me = players.get(mySlot)
        if (me && me.vehicleId !== id) {
          me.vehicleId = id
          me.vehicleReady = Boolean(id)
          broadcastRoomState()
        }
      } else if (role === 'player' && viewer && joinSent) {
        sendJoin()
      }
    })
  }

  function sendTelemetry(telemetry) {
    if (!telemetry || typeof telemetry !== 'object') return
    if (Array.isArray(telemetry.events)) addLocalEvents(telemetry.events)
    lastTelemetry = { ...telemetry, events: undefined }

    const lean = {
      pos: telemetry.pos,
      rot: telemetry.rot,
      speed: telemetry.speed,
      progress: telemetry.progress,
      finished: Boolean(telemetry.finished),
      finishTime: telemetry.finishTime,
    }
    // This player's recent events, passed on as they are (see the header).
    const events = myEvents.list()
    if (events.length) lean.events = events
    // Unchanged telemetry (e.g. waiting on the start line) is not resent.
    const key = JSON.stringify(lean)
    if (key === lastTelemetryKey) return

    if (role === 'host') {
      lastTelemetryKey = key
      const current = players.get(mySlot) || { slot: mySlot, id: 'host' }
      applyTelemetry(current, lean)
      players.set(mySlot, current)
      broadcastRoomState()
    } else if (role === 'player' && viewer && joinSent) {
      if (viewer.sendMessage({ type: 'telemetry', ...lean })) lastTelemetryKey = key
    }
  }

  /** This player's new events: sent at once with the latest telemetry. */
  function sendEvents(events) {
    if (!addLocalEvents(events)) return
    if (lastTelemetry) sendTelemetry(lastTelemetry)
    else if (role === 'host') broadcastRoomState()
  }

  function startCountdown() {
    if (role !== 'host') return
    if (countdownTimer) timers.clearInterval(countdownTimer)

    roomStatus = 'countdown'
    countdownSeconds = 3
    broadcastRoomState()

    countdownTimer = timers.setInterval(() => {
      countdownSeconds--
      if (countdownSeconds <= 0) {
        timers.clearInterval(countdownTimer)
        countdownTimer = null
        roomStatus = 'in_race'
        countdownSeconds = 0
      }
      broadcastRoomState()
    }, 1000)
  }

  /**
   * Leave the current room on this page. `notifyRoom: false` keeps the
   * room's other players connected to the signalling (a bfcache restore).
   * `keepPayloads` keeps the vehicle payloads of a room this page stays in.
   */
  function cleanup({ notifyRoom = true, keepPayloads = false } = {}) {
    session++
    if (countdownTimer) {
      timers.clearInterval(countdownTimer)
      countdownTimer = null
    }
    if (broadcaster) {
      const b = broadcaster
      broadcaster = null
      try {
        b.stop(notifyRoom ? undefined : { notifyRoom: false })
      } catch {}
    }
    if (viewer) {
      const v = viewer
      viewer = null
      try {
        v.stop()
      } catch {}
    }
    players.clear()
    viewerSlotMap.clear()
    viewerLastMsg.clear()
    roomCapacity = DEFAULT_CAPACITY
    legacyInline.clear()
    deliveredToElm.clear()
    if (!keepPayloads) exchange.resetSession()
    stopTimers()
    playerSlots.clear()
    connState = 'none'
    connDeadline = null
    lostReason = ''
    hostSlot = 1
    hostDisconnectedAt = 0
    everHadGuest = false
    lastRoomSnapshot = null
    successorId = ''
    joinSent = false
    lastTelemetryKey = ''
    lastTelemetry = null
    myEvents.clear()
    eventLogs.clear()
    inbox.clear()
    eventPrefix = ''
    role = null
    roomId = null
    roomCourseId = ''
    roomStatus = 'lobby'
  }

  // Hook Elm ports
  ports?.createMultiplayerRoom?.subscribe(({ roomId: rId, courseId, name, vehicle, vehicleHash, maxPlayers }) => {
    startHost(rId, courseId, preferDefaultName(name), vehicle ?? vehicleHash, maxPlayers)
  })

  ports?.joinMultiplayerRoom?.subscribe(({ roomId: rId, name, vehicle, vehicleHash }) => {
    const payload = vehicle ?? vehicleHash
    const resolvedName = preferDefaultName(name)
    const target = rId || (role === 'player' ? roomId : '') || lastRoomId || readPendingRoomId()
    if (resilient && target) {
      resumeOrJoin(target, resolvedName, payload)
    } else if (role === 'player' && viewer && target === roomId) {
      // Already in that room: only the vehicle changes.
      setVehicle(payload)
    } else if (target) {
      joinRoom(target, resolvedName, payload)
    } else {
      reportError('No room code to join. Open the room link from the host.')
    }
  })

  ports?.setMultiplayerVehicle?.subscribe((payload) => {
    setVehicle(payload)
  })

  ports?.sendMultiplayerTelemetry?.subscribe((telemetry) => {
    try {
      sendTelemetry(telemetry)
    } catch (err) {
      console.warn('[multiplayer] sendMultiplayerTelemetry failed', err)
    }
  })

  ports?.sendMultiplayerEvents?.subscribe((events) => {
    try {
      sendEvents(events)
    } catch (err) {
      console.warn('[multiplayer] sendMultiplayerEvents failed', err)
    }
  })

  ports?.startMultiplayerCountdown?.subscribe(() => {
    startCountdown()
  })

  // Tells Elm the page is in no room: a room state with an empty room id and
  // role. Read it with `Game.Multiplayer.decodeRoomUpdate` (`Nothing`), not as
  // a room, or the menu shows a room with no code whose Leave only sends this
  // again.
  ports?.leaveMultiplayerRoom?.subscribe(() => {
    leaveRoom()
  })

  /** Leave on purpose: the room is not resumed after this. */
  function leaveRoom() {
    const rid = roomId || lastRoomId
    if (resilient && role === 'host' && broadcaster) {
      // Hand the room to the first connected player instead of closing it:
      // the others keep their signalling and get the new host's offer.
      const next = Array.from(players.values())
        .filter((p) => p.slot !== mySlot && p.connected !== false && validPlayerId(p.playerId) && !p.playerId.startsWith('v:'))
        .sort((a, b) => a.slot - b.slot)[0]
      if (next) {
        const b = broadcaster
        broadcaster = null
        try {
          b.broadcast?.({ type: 'host_leaving', reason: 'leave', successor: next.playerId })
        } catch {}
        // Let the message leave before the channels close.
        timers.setTimeout(() => {
          try { b.stop({ notifyRoom: false }) } catch {}
        }, LEAVE_FLUSH_MS)
      }
    } else if (resilient && role === 'player' && viewer) {
      // Tell the host to free the seat now; stop once the message is out.
      const v = viewer
      viewer = null
      let sent = false
      try { sent = v.sendMessage({ type: 'leaving' }) } catch {}
      if (sent) {
        timers.setTimeout(() => {
          try { v.stop() } catch {}
        }, LEAVE_FLUSH_MS)
      } else {
        try { v.stop() } catch {}
      }
    }
    cleanup()
    if (resilient && rid) storageRemove(sessionKey(rid))
    emitRoomState()
  }

  return {
    startHost,
    joinRoom,
    resumeOrJoin,
    leaveRoom,
    savedName,
    /** Whether reconnect, resume and migration are on. */
    resilient,
    get playerId() {
      return myPlayerId
    },
    /** The latest `multiplayerConnectionChanged` message. */
    connection: () => connectionMessage(),
    setVehicle,
    sendTelemetry,
    sendEvents,
    startCountdown,
    cleanup,
    /** Debug counters: payloads sent per peer, `need` messages, retries. */
    stats: () => ({
      payloadSends: Object.fromEntries(exchange.stats.payloadSends),
      needSends: exchange.stats.needSends,
      retries: exchange.stats.retries,
      cached: exchange.payloads.size,
    }),
    get vehicleId() {
      return myVehicleId
    },
    exchange,
  }
}
