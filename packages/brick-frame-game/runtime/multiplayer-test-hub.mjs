// Test doubles for resilient multiplayer rooms (multiplayer-resilience.test.mjs,
// multiplayer-migration.test.mjs): a fake signalling room that refuses a second
// broadcaster like the worker's 409, fake DataChannels, a fake clock, a
// Storage and a window.
import { createMultiplayerManager } from './multiplayer.js'

const tick = () => new Promise((resolve) => setTimeout(resolve, 0))

export async function settle(rounds = 20) {
  for (let i = 0; i < rounds; i++) await tick()
}

export function createClock() {
  let t = 1_000_000
  let nextId = 1
  const pending = new Map()
  const clock = {
    now: () => t,
    setTimeout(fn, ms) {
      const id = nextId++
      pending.set(id, { fn, at: t + Math.max(0, ms || 0) })
      return id
    },
    clearTimeout(id) {
      pending.delete(id)
    },
    setInterval(fn, ms) {
      const id = nextId++
      const arm = () => pending.set(id, { fn: () => { arm(); fn() }, at: t + ms })
      arm()
      return id
    },
    clearInterval(id) {
      pending.delete(id)
    },
    /** Run every timer due within `ms`, letting promises settle in between. */
    async run(ms, step = 100) {
      const end = t + ms
      while (t < end) {
        const stop = Math.min(end, t + step)
        for (;;) {
          let next = null
          for (const [id, p] of pending) if (p.at <= stop && (!next || p.at < next[1].at)) next = [id, p]
          if (!next) break
          pending.delete(next[0])
          t = Math.max(t, next[1].at)
          next[1].fn()
          await settle(3)
        }
        t = stop
        await settle(3)
      }
    },
  }
  return clock
}

export class MemStorage {
  constructor() {
    this.map = new Map()
  }
  getItem(k) {
    return this.map.has(k) ? this.map.get(k) : null
  }
  setItem(k, v) {
    this.map.set(k, String(v))
  }
  removeItem(k) {
    this.map.delete(k)
  }
  key(i) {
    return Array.from(this.map.keys())[i] ?? null
  }
  get length() {
    return this.map.size
  }
}

export class FakeWindow {
  constructor() {
    this.listeners = new Map()
  }
  addEventListener(type, fn) {
    if (!this.listeners.has(type)) this.listeners.set(type, [])
    this.listeners.get(type).push(fn)
  }
  emit(type, ev = {}) {
    for (const fn of this.listeners.get(type) || []) fn(ev)
  }
}

/** One signalling room plus the DataChannels between its peers. */
export function createRoomHub() {
  const hub = {
    broadcaster: null,
    viewers: new Map(),
    nextViewer: 1,
    wire: [],
    frozen: new Set(),
    starts: 0,
    refusals: 0,
    closes: 0,
    /** When set, broadcaster starts wait for it (to make two race). */
    gate: null,
  }

  class FakeBroadcaster {
    constructor(_url, opts) {
      this.opts = opts
      this.dcs = new Map()
      this.stopped = false
      this.latest = undefined
    }
    async start() {
      hub.starts++
      await null
      if (hub.gate) await hub.gate
      if (this.stopped) throw new Error('Broadcast cancelled.')
      if (hub.broadcaster && hub.broadcaster !== this) {
        hub.refusals++
        throw new Error('Failed to connect to signaling service.')
      }
      hub.broadcaster = this
      for (const v of hub.viewers.values()) this.connectViewer(v)
    }
    connectViewer(v) {
      const link = { readyState: 'open', viewer: v }
      this.dcs.set(v.viewerId, link)
      v.attach(this, link)
    }
    deliver(viewerId, msg) {
      const link = this.dcs.get(viewerId)
      if (!link || link.readyState !== 'open') return false
      if (hub.frozen.has(this)) return true
      const raw = JSON.stringify(msg)
      hub.wire.push({ from: 'host', to: viewerId, msg: JSON.parse(raw) })
      queueMicrotask(() => {
        if (link.readyState === 'open') link.viewer.receive(JSON.parse(raw))
      })
      return true
    }
    push(msg) {
      this.latest = msg
      for (const id of Array.from(this.dcs.keys())) this.deliver(id, msg)
    }
    sendTo(viewerId, msg) {
      return this.deliver(viewerId, msg)
    }
    broadcast(msg) {
      for (const id of Array.from(this.dcs.keys())) this.deliver(id, msg)
    }
    dropViewer(viewerId) {
      const link = this.dcs.get(viewerId)
      this.dcs.delete(viewerId)
      if (link) link.readyState = 'closed'
    }
    openChannelCount() {
      return Array.from(this.dcs.values()).filter((l) => l.readyState === 'open').length
    }
    closeLinks() {
      for (const [id, link] of Array.from(this.dcs)) {
        link.readyState = 'closed'
        this.dcs.delete(id)
        if (link.viewer.link === link) link.viewer.channelClosed()
      }
    }
    stop({ notifyRoom = true } = {}) {
      if (this.stopped) return
      this.stopped = true
      if (hub.broadcaster === this) hub.broadcaster = null
      this.closeLinks()
      if (notifyRoom) {
        hub.closes++
        for (const v of Array.from(hub.viewers.values())) v.roomClosed()
      }
      this.opts.onStatus?.('ended')
    }
    /** The page is gone (reload, killed tab): no message, the links drop. */
    crash() {
      this.stopped = true
      if (hub.broadcaster === this) hub.broadcaster = null
      this.closeLinks()
    }
    /** The signalling socket dropped (the links stay unless `alsoLinks`). */
    dropSignal(alsoLinks = false) {
      if (hub.broadcaster === this) hub.broadcaster = null
      if (alsoLinks) this.closeLinks()
      this.opts.onStatus?.('reconnecting')
    }
    /** A dropped signalling socket reconnects, if the room is free. */
    reconnectSignal() {
      if (hub.broadcaster && hub.broadcaster !== this) return false
      hub.broadcaster = this
      this.opts.onStatus?.('live')
      for (const v of hub.viewers.values()) if (!this.dcs.has(v.viewerId)) this.connectViewer(v)
      return true
    }
  }

  class FakeViewer {
    constructor(_url, _room, opts) {
      this.opts = opts
      this.viewerId = `v${hub.nextViewer++}`
      this.link = null
      this.host = null
      this.stopped = false
    }
    async start() {
      hub.viewers.set(this.viewerId, this)
      queueMicrotask(() => {
        if (hub.broadcaster && hub.viewers.get(this.viewerId) === this) hub.broadcaster.connectViewer(this)
      })
    }
    attach(host, link) {
      this.host = host
      this.link = link
      if (host.latest !== undefined) host.deliver(this.viewerId, host.latest)
      this.opts.onChannelOpen?.()
    }
    receive(msg) {
      if (!this.stopped) this.opts.onSnapshot(msg)
    }
    sendMessage(msg) {
      const link = this.link
      if (!link || link.readyState !== 'open' || this.stopped) return false
      const raw = JSON.stringify(msg)
      hub.wire.push({ from: this.viewerId, to: 'host', msg: JSON.parse(raw) })
      const host = this.host
      queueMicrotask(() => {
        if (link.readyState === 'open') host.opts.onParticipantMessage(this.viewerId, JSON.parse(raw))
      })
      return true
    }
    channelClosed() {
      this.link = null
      if (this.stopped) return
      this.opts.onStatus?.('reconnecting')
      this.opts.onChannelClose?.()
    }
    roomClosed() {
      if (this.opts.reconnectOnClosed) {
        this.opts.onStatus?.('closed')
      } else {
        hub.viewers.delete(this.viewerId)
        this.opts.onStatus?.('ended')
      }
    }
    leaveLink() {
      const link = this.link
      this.link = null
      if (link && link.readyState === 'open') {
        link.readyState = 'closed'
        this.host.dcs.delete(this.viewerId)
        this.host.opts.onParticipantLeave(this.viewerId)
      }
    }
    stop() {
      this.stopped = true
      hub.viewers.delete(this.viewerId)
      this.leaveLink()
      this.opts.onStatus?.('ended')
    }
    /** The page is gone: its link and socket drop without a word. */
    crash() {
      this.stopped = true
      hub.viewers.delete(this.viewerId)
      this.leaveLink()
    }
  }

  return { hub, FakeBroadcaster, FakeViewer }
}

/** A page: its ports, its manager, its tab storage. */
export function makePage(env, clock, { storage = new MemStorage(), win = new FakeWindow(), BroadcastChannel = null } = {}) {
  const out = { states: [], conns: [], errors: [], loaded: [], storage, win }
  out.ports = {
    multiplayerRoomStateChanged: { send: (s) => out.states.push(s) },
    multiplayerConnectionChanged: { send: (c) => out.conns.push(c) },
    multiplayerError: { send: (e) => out.errors.push(e) },
    multiplayerVehicleLoaded: { send: (v) => out.loaded.push(v) },
  }
  out.mgr = createMultiplayerManager(out.ports, 'http://signalling.invalid', {
    resilient: true,
    Broadcaster: env.FakeBroadcaster,
    Viewer: env.FakeViewer,
    storage,
    window: win,
    BroadcastChannel,
    now: clock.now,
    setTimeout: clock.setTimeout,
    clearTimeout: clock.clearTimeout,
    setInterval: clock.setInterval,
    clearInterval: clock.clearInterval,
    retryMs: 50,
  })
  out.state = () => out.states.at(-1)
  out.conn = () => out.conns.at(-1)
  return out
}

/** The same tab reloaded: a new page with the old tab's sessionStorage. */
export function reloadPage(env, clock, page) {
  return makePage(env, clock, { storage: page.storage })
}

export async function openRoom(env, clock, guests = 2, roomId = 'ROOMA') {
  const host = makePage(env, clock)
  host.mgr.startHost(roomId, 'course', 'Host', 'Cutter', 4)
  await clock.run(100)
  const players = []
  for (let i = 0; i < guests; i++) {
    const g = makePage(env, clock)
    g.mgr.resumeOrJoin(roomId, `G${i + 1}`, `Boat${i + 1}`)
    await clock.run(100)
    players.push(g)
  }
  await clock.run(200)
  return { host, players }
}

/**
 * The page is gone (closed, crashed, reloading): its links drop without a
 * word and its runtime stops. Its sessionStorage stays for a reload.
 */
export function gone(page) {
  page.mgr.cleanup({ notifyRoom: false })
}
