// Live-model sharing over WebRTC for Brick Play.
// The broadcaster opens an RTCPeerConnection and RTCDataChannel ("state")
// per viewer and pushes model snapshots over them; viewers receive and render.
// A Cloudflare Worker + Durable Object signaling service relays SDP offers/answers
// and ICE candidates without seeing model data (DataChannels are DTLS-encrypted end-to-end).

export const DEFAULT_SIGNALING_URL = (
  typeof import.meta !== 'undefined' && import.meta.env?.VITE_SIGNALING_URL
    ? import.meta.env.VITE_SIGNALING_URL
    : 'https://broadcast-signaling.palikkaharrastajat.workers.dev'
).replace(/\/+$/, '')

export const DEFAULT_ICE = [
  { urls: ['stun:stun.cloudflare.com:3478', 'stun:stun.l.google.com:19302'] },
]

export const ROOM_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'

export const DATA_CHANNEL = 'state'

export const CHUNK_SIZE = 48 * 1024

export function isSharingEnabled(signalingUrl = DEFAULT_SIGNALING_URL) {
  return !!(signalingUrl || DEFAULT_SIGNALING_URL)
}

export function randomRoomId(len = 7) {
  const rnd = new Uint32Array(len)
  if (typeof crypto !== 'undefined' && crypto.getRandomValues) {
    crypto.getRandomValues(rnd)
  } else {
    for (let i = 0; i < len; i++) {
      rnd[i] = Math.floor(Math.random() * 0xffffffff)
    }
  }
  let id = ''
  for (let i = 0; i < len; i++) {
    id += ROOM_ALPHABET[rnd[i] % ROOM_ALPHABET.length]
  }
  return id
}

export function roomWsUrl(signalingUrl, roomId, role, extraQuery = '') {
  const base = (signalingUrl || DEFAULT_SIGNALING_URL || '').replace(/\/+$/, '')
  const query = `role=${role}${extraQuery ? `&${extraQuery}` : ''}`
  if (base) {
    const wsBase = base.replace(/^http/, 'ws')
    return `${wsBase}/room/${roomId}?${query}`
  }
  if (typeof window !== 'undefined' && window.location) {
    const proto = window.location.protocol === 'https:' ? 'wss:' : 'ws:'
    return `${proto}//${window.location.host}/room/${roomId}?${query}`
  }
  return `ws://localhost:8787/room/${roomId}?${query}`
}

/** Delays (ms) between a reconnecting broadcaster's signalling attempts. */
export const BROADCASTER_RECONNECT_DELAYS = [500, 1000, 2000, 4000, 8000]

/** How often a `reconnect: true` broadcaster sends its signalling keep-alive. */
export const BROADCASTER_HEARTBEAT_MS = 10000

export async function getIceConfig(signalingUrl = DEFAULT_SIGNALING_URL) {
  const base = (signalingUrl || DEFAULT_SIGNALING_URL || '').replace(/\/+$/, '')
  let iceServers = DEFAULT_ICE
  if (!base) {
    return {
      iceServers,
      bundlePolicy: 'max-bundle',
    }
  }
  if (typeof fetch === 'function') {
    const controller = typeof AbortController !== 'undefined' ? new AbortController() : null
    const timer = controller ? setTimeout(() => controller.abort(), 5000) : null
    try {
      const res = await fetch(`${base}/turn-credentials`, {
        signal: controller?.signal,
      })
      if (res.ok) {
        const data = await res.json()
        if (Array.isArray(data?.iceServers) && data.iceServers.length > 0) {
          iceServers = data.iceServers
        }
      }
    } catch {
      // offline or no TURN configured: STUN only
    } finally {
      if (timer) clearTimeout(timer)
    }
  }
  return {
    iceServers,
    bundlePolicy: 'max-bundle',
  }
}

export function splitChunks(payload, id = 1, chunkSize = CHUNK_SIZE) {
  let actualId = id
  let actualChunkSize = chunkSize

  if (typeof id === 'object' && id !== null) {
    if (typeof id.id === 'number') actualId = id.id
    if (typeof id.chunkSize === 'number') actualChunkSize = id.chunkSize
  }

  const raw = typeof payload === 'string' ? payload : JSON.stringify(payload)
  const total = Math.ceil(raw.length / actualChunkSize) || 1
  const chunks = []
  for (let index = 0; index < total; index++) {
    const data = raw.slice(index * actualChunkSize, (index + 1) * actualChunkSize)
    chunks.push({ type: 'chunk', id: actualId, index, total, data })
  }
  return chunks
}

export class ChunkReassembler {
  constructor(maxSessions = 10) {
    this.maxSessions = maxSessions
    this.sessions = new Map()
  }

  addChunk(msg) {
    if (!msg || typeof msg !== 'object') return null
    const { id, index, total, data } = msg
    if (
      typeof id !== 'number' ||
      !Number.isInteger(index) ||
      !Number.isInteger(total) ||
      total <= 0 ||
      index < 0 ||
      index >= total ||
      typeof data !== 'string'
    ) {
      return null
    }
    let session = this.sessions.get(id)
    if (!session) {
      session = { total, received: 0, chunks: new Array(total) }
      this.sessions.set(id, session)
      if (this.sessions.size > this.maxSessions) {
        const oldestKey = this.sessions.keys().next().value
        if (oldestKey !== undefined) this.sessions.delete(oldestKey)
      }
    }
    if (session.chunks[index] === undefined) {
      session.chunks[index] = data
      session.received++
    }
    if (session.received === session.total) {
      this.sessions.delete(id)
      return session.chunks.join('')
    }
    return null
  }

  push(msg) {
    return this.addChunk(msg)
  }

  addChunkAndParse(msg) {
    const full = this.addChunk(msg)
    if (full === null) return null
    try {
      return JSON.parse(full)
    } catch {
      return null
    }
  }

  clear() {
    this.sessions.clear()
  }
}

function normalizeBytes(bytes) {
  if (bytes instanceof Uint8Array) {
    return Array.from(bytes)
  }
  if (bytes && bytes.buffer instanceof ArrayBuffer && typeof bytes.byteLength === 'number') {
    return Array.from(new Uint8Array(bytes.buffer, bytes.byteOffset || 0, bytes.byteLength))
  }
  return bytes
}

function parseBroadcasterArgs(arg1, arg2, arg3) {
  let opts = {}
  if (typeof arg1 === 'function') {
    opts = {
      onViewers: arg1,
      onError: arg2,
      onStatus: typeof arg3 === 'function' ? arg3 : undefined,
    }
  } else if (typeof arg1 === 'string') {
    opts = {
      signalingUrl: arg1,
      ...(typeof arg2 === 'object' ? arg2 : {}),
    }
  } else if (typeof arg1 === 'object' && arg1 !== null) {
    opts = { ...arg1 }
  }
  return opts
}

function parseViewerArgs(arg1, arg2, arg3, arg4) {
  let opts = {}
  if (typeof arg1 === 'string' && typeof arg2 === 'function') {
    opts = {
      roomId: arg1,
      onSnapshot: arg2,
      onStatus: arg3,
      onError: arg4,
    }
  } else if (typeof arg1 === 'string' && typeof arg2 === 'string') {
    opts = {
      signalingUrl: arg1,
      roomId: arg2,
      ...(typeof arg3 === 'object' ? arg3 : {}),
    }
  } else if (typeof arg1 === 'string' && typeof arg2 === 'object' && arg2 !== null) {
    if (arg2.roomId) {
      opts = { signalingUrl: arg1, ...arg2 }
    } else {
      opts = { roomId: arg1, ...arg2 }
    }
  } else if (typeof arg1 === 'object' && arg1 !== null) {
    opts = { ...arg1 }
  }
  return opts
}

/**
 * The host side of a room: one RTCPeerConnection and DataChannel per viewer.
 *
 * Options beyond the callbacks (all default to the original behaviour, which
 * brick-city's `city-sync.js` relies on):
 *
 *   - `reconnect: true`: a signalling socket that drops after it was open is
 *     reconnected with backoff (`BROADCASTER_RECONNECT_DELAYS`) instead of
 *     ending the broadcast. DataChannels stay up meanwhile (they are
 *     peer-to-peer), `onStatus('reconnecting')` and then `onStatus('live')`
 *     are reported, and the room's `viewer_join` replay skips viewers whose
 *     channel is still open. It also sends a `ping` text frame every
 *     `heartbeatMs` (default `BROADCASTER_HEARTBEAT_MS`), which a signalling
 *     worker with a WebSocket auto-response uses to tell a live socket from a
 *     half-open one.
 *   - `closeOnUnload: false`: do not tell the room it closed on
 *     `beforeunload` (a reloading host means to come back).
 *   - `takeover: true`: ask the signalling worker to replace a broadcaster
 *     socket that stopped answering its keep-alive (`&takeover=1`; older
 *     workers ignore it and answer 409 as before).
 *   - `setTimeout`, `clearTimeout`, `setInterval`, `clearInterval`: timers,
 *     for tests.
 *
 * `stop({ notifyRoom: false })` ends this page's side without sending the
 * room its `close` (which makes the worker drop every viewer).
 */
export class Broadcaster {
  constructor(signalingUrlOrOptions = {}, maybeOptions = {}, maybeThird = undefined) {
    const opts = parseBroadcasterArgs(signalingUrlOrOptions, maybeOptions, maybeThird)
    this.signalingUrl = (opts.signalingUrl || DEFAULT_SIGNALING_URL || '').replace(/\/+$/, '')
    this.roomId = opts.roomId || randomRoomId()
    this.onViewers = opts.onViewers || (() => {})
    this.onStatus = opts.onStatus || (() => {})
    this.onError = opts.onError || (() => {})
    this.onWarning = opts.onWarning || opts.onError || (() => {})
    this.onParticipantJoin = opts.onParticipantJoin || (() => {})
    this.onParticipantMessage = opts.onParticipantMessage || (() => {})
    this.onParticipantLeave = opts.onParticipantLeave || (() => {})
    this.authToken = typeof opts.authToken === 'string' ? opts.authToken.trim() : ''
    this.WebSocketClass = opts.WebSocket || (typeof globalThis !== 'undefined' ? globalThis.WebSocket : undefined)
    this.RTCPeerConnectionClass = opts.RTCPeerConnection || (typeof globalThis !== 'undefined' ? globalThis.RTCPeerConnection : undefined)

    this.ws = undefined
    this.pcs = new Map()
    this.dcs = new Map()
    this.reassemblers = new Map()
    this.pendingCandidates = new Map()
    this.optsIceServers = !!opts.iceServers
    this.iceConfig = { iceServers: opts.iceServers || DEFAULT_ICE, bundlePolicy: 'max-bundle' }
    this.latestBytes = undefined
    this.latestAnimation = undefined
    this.stopped = false
    this.opened = false
    this.rejectConnect = undefined
    this.connectTimeout = null
    this.nextChunkId = 1

    this.reconnect = Boolean(opts.reconnect)
    this.closeOnUnload = opts.closeOnUnload !== false
    this.takeover = Boolean(opts.takeover)
    this.heartbeatMs = opts.heartbeatMs ?? (this.reconnect ? BROADCASTER_HEARTBEAT_MS : 0)
    this.reconnectDelays = opts.reconnectDelays || BROADCASTER_RECONNECT_DELAYS
    this.timers = {
      setTimeout: opts.setTimeout || ((fn, ms) => setTimeout(fn, ms)),
      clearTimeout: opts.clearTimeout || ((id) => clearTimeout(id)),
      setInterval: opts.setInterval || ((fn, ms) => setInterval(fn, ms)),
      clearInterval: opts.clearInterval || ((id) => clearInterval(id)),
    }
    this.reconnectAttempt = 0
    this.reconnectTimer = null
    this.heartbeatTimer = null
    /** True while a `reconnect: true` broadcaster has lost its signalling. */
    this.reconnecting = false
  }

  /** How many viewers this broadcaster has an open DataChannel to. */
  openChannelCount() {
    let n = 0
    for (const dc of this.dcs.values()) if (dc.readyState === 'open') n++
    return n
  }

  watchUrl(baseUrl) {
    if (baseUrl) {
      const clean = baseUrl.replace(/#.*$/, '').replace(/\/+$/, '')
      return `${clean}/#watch=${this.roomId}`
    }
    if (typeof location !== 'undefined') {
      return `${location.origin}${location.pathname}#watch=${this.roomId}`
    }
    return `#watch=${this.roomId}`
  }

  async start(initialBytes, initialAnimation) {
    if (initialBytes !== undefined) this.latestBytes = initialBytes
    if (initialAnimation !== undefined) this.latestAnimation = Boolean(initialAnimation)
    const icePromise = (!this.optsIceServers && this.signalingUrl)
      ? getIceConfig(this.signalingUrl)
      : Promise.resolve(this.iceConfig)
    const connectPromise = this.connect()
    const [iceConfig] = await Promise.all([icePromise, connectPromise])
    this.iceConfig = iceConfig
    if (this.stopped) return
    if (this.closeOnUnload && typeof window !== 'undefined' && window.addEventListener) {
      window.addEventListener('beforeunload', this.beforeUnload)
    }
  }

  beforeUnload = () => {
    try {
      this.send({ type: 'close' })
    } catch {
      // ignore
    }
  }

  socketUrl() {
    const parts = []
    if (this.takeover) parts.push('takeover=1')
    if (this.authToken) parts.push(`authToken=${encodeURIComponent(this.authToken)}`)
    return roomWsUrl(this.signalingUrl, this.roomId, 'broadcaster', parts.join('&'))
  }

  /** Listen to a signalling socket's messages and keep-alive. */
  attachSignal(ws) {
    ws.addEventListener('message', async (e) => {
      if (this.ws !== ws) return
      try {
        const msg = typeof e.data === 'string' ? JSON.parse(e.data) : e.data
        if (msg && typeof msg === 'object') {
          await this.onSignal(msg)
        }
      } catch {
        // ignore malformed signal (and the keep-alive's `pong`)
      }
    })
  }

  sendHeartbeat() {
    if (this.ws?.readyState === 1) {
      try {
        this.ws.send('ping')
      } catch {
        // ignore send error
      }
    }
  }

  /**
   * Keep-alive: one `ping` as soon as the socket is open (so the worker can
   * tell this socket is live from the start), then every `heartbeatMs`.
   */
  startHeartbeat() {
    if (!this.heartbeatMs) return
    this.sendHeartbeat()
    if (this.heartbeatTimer) return
    this.heartbeatTimer = this.timers.setInterval(() => this.sendHeartbeat(), this.heartbeatMs)
  }

  /** `reconnect: true`: the signalling dropped after it was open; try again. */
  scheduleReconnect() {
    if (this.stopped || this.reconnectTimer) return
    if (!this.reconnecting) {
      this.reconnecting = true
      this.onStatus('reconnecting')
    }
    const delays = this.reconnectDelays
    const delay = delays[Math.min(this.reconnectAttempt, delays.length - 1)]
    this.reconnectAttempt++
    this.reconnectTimer = this.timers.setTimeout(() => {
      this.reconnectTimer = null
      if (!this.stopped) this.reopen()
    }, delay)
  }

  reopen() {
    const WS = this.WebSocketClass || globalThis.WebSocket
    let ws
    try {
      ws = new WS(this.socketUrl())
    } catch {
      this.scheduleReconnect()
      return
    }
    this.ws = ws
    let opened = false
    let timeout = null
    const drop = () => {
      if (timeout) {
        this.timers.clearTimeout(timeout)
        timeout = null
      }
      if (this.stopped || this.ws !== ws) return
      try { ws.close() } catch {}
      this.scheduleReconnect()
    }
    // Like connect(): a socket that never opens is given up on and retried.
    timeout = this.timers.setTimeout(() => {
      timeout = null
      if (!opened) drop()
    }, 15000)
    ws.addEventListener('open', () => {
      opened = true
      if (timeout) this.timers.clearTimeout(timeout)
      timeout = null
      if (this.stopped || this.ws !== ws) return
      this.reconnecting = false
      this.reconnectAttempt = 0
      this.startHeartbeat()
      this.onStatus('live')
    })
    this.attachSignal(ws)
    ws.addEventListener('error', drop)
    ws.addEventListener('close', drop)
  }

  connect() {
    this.onStatus('connecting')
    const url = this.socketUrl()
    const WS = this.WebSocketClass || globalThis.WebSocket
    if (!WS) {
      const err = new Error('WebSocket is not available')
      this.onError(err.message)
      return Promise.reject(err)
    }
    const ws = new WS(url)
    this.ws = ws

    return new Promise((resolve, reject) => {
      let settled = false

      const finish = (error) => {
        if (settled) return
        settled = true
        if (this.connectTimeout) {
          this.timers.clearTimeout(this.connectTimeout)
          this.connectTimeout = null
        }
        this.rejectConnect = undefined
        if (error) reject(error)
        else resolve()
      }

      const fail = () => {
        if (this.stopped || this.ws !== ws) return
        if (!this.opened) {
          finish(new Error('Failed to connect to signaling service.'))
          try { ws.close() } catch {}
          return
        }
        if (this.reconnect) {
          // Keep the DataChannels: they do not need the signalling.
          try { ws.close() } catch {}
          this.scheduleReconnect()
          return
        }
        this.stop()
        this.onError('Connection to signaling service lost.')
      }

      this.connectTimeout = this.timers.setTimeout(() => {
        if (!this.opened) {
          finish(new Error('Signaling connection timed out.'))
          try { ws.close() } catch {}
        }
      }, 15000)

      this.rejectConnect = (error) => finish(error)

      ws.addEventListener('open', () => {
        if (this.stopped || this.ws !== ws) {
          finish(new Error('Broadcast cancelled.'))
          try { ws.close() } catch {}
          return
        }
        this.opened = true
        this.onStatus('live')
        this.startHeartbeat()
        finish()
      })

      this.attachSignal(ws)

      ws.addEventListener('error', fail)
      ws.addEventListener('close', fail)
    })
  }

  push(bytes) {
    this.latestBytes = bytes
    for (const dc of this.dcs.values()) {
      this.sendSnapshot(dc, bytes)
    }
  }

  /**
   * Send one message to a single viewer (chunked like snapshots when large).
   * The viewer receives it through `onSnapshot`. Unlike `push`, it is not
   * replayed to viewers that connect later. Returns false if that viewer's
   * channel is not open.
   */
  sendTo(viewerId, msg) {
    const dc = this.dcs.get(viewerId)
    if (!dc || dc.readyState !== 'open') return false
    this.sendSnapshot(dc, msg)
    return true
  }

  /**
   * Send one message to every viewer with an open channel, like `sendTo`
   * each. Unlike `push`, it is not replayed to viewers that connect later.
   */
  broadcast(msg) {
    for (const dc of this.dcs.values()) {
      this.sendSnapshot(dc, msg)
    }
  }

  pushAnimation(playing) {
    this.latestAnimation = Boolean(playing)
    for (const dc of this.dcs.values()) {
      this.sendAnimation(dc, this.latestAnimation)
    }
  }

  sendAnimation(dc, playing) {
    if (!dc || dc.readyState !== 'open') return
    const payload = { type: 'animation', playing: Boolean(playing) }
    try {
      dc.send(JSON.stringify(payload))
    } catch {
      // ignore send error
    }
  }

  sendSnapshot(dc, bytes) {
    if (!dc || dc.readyState !== 'open') return
    const normalized = normalizeBytes(bytes)
    const payload = { type: 'snapshot', bytes: normalized }
    const raw = JSON.stringify(payload)
    if (raw.length <= CHUNK_SIZE) {
      try {
        dc.send(raw)
      } catch {
        // ignore send error
      }
      return
    }
    const id = this.nextChunkId++
    if (this.nextChunkId > 0x7fffffff) this.nextChunkId = 1
    const chunks = splitChunks(raw, id, CHUNK_SIZE)
    for (const chunk of chunks) {
      if (dc.readyState !== 'open') break
      try {
        dc.send(JSON.stringify(chunk))
      } catch {
        break
      }
    }
  }

  async onSignal(msg) {
    switch (msg.type) {
      case 'viewer_join':
        if (msg.viewerId) {
          try {
            this.onParticipantJoin(msg.viewerId, {
              verifiedMember:
                typeof msg.verifiedMember === 'boolean' ? msg.verifiedMember : undefined,
              memberUserId:
                typeof msg.memberUserId === 'string' ? msg.memberUserId : undefined,
            })
          } catch {
            // ignore callback error
          }
        }
        // A reconnecting broadcaster hears of every viewer again: keep the
        // ones whose channel survived the signalling drop.
        if (this.reconnect && this.dcs.get(msg.viewerId)?.readyState === 'open') break
        if (msg.viewerId) await this.addViewer(msg.viewerId)
        break
      case 'answer':
        if (msg.viewerId) {
          const pc = this.pcs.get(msg.viewerId)
          if (pc) {
            await pc.setRemoteDescription(msg.answer)
            const queued = this.pendingCandidates.get(msg.viewerId) ?? []
            this.pendingCandidates.delete(msg.viewerId)
            for (const c of queued) {
              try {
                await pc.addIceCandidate(c)
              } catch {
                // ignore late candidate
              }
            }
          }
        }
        break
      case 'candidate':
        if (msg.viewerId && msg.candidate) {
          const pc = this.pcs.get(msg.viewerId)
          if (!pc || !pc.remoteDescription) {
            const queued = this.pendingCandidates.get(msg.viewerId) ?? []
            queued.push(msg.candidate)
            this.pendingCandidates.set(msg.viewerId, queued)
          } else {
            try {
              await pc.addIceCandidate(msg.candidate)
            } catch {
              // ignore late candidate
            }
          }
        }
        break
      case 'viewer_leave':
        if (msg.viewerId) this.handleViewerLeave(msg.viewerId)
        break
      case 'viewers':
        if (typeof msg.count === 'number') this.onViewers(msg.count)
        break
    }
  }

  handleViewerLeave(viewerId) {
    if (this.stopped) return
    if (!this.pcs.has(viewerId) && !this.dcs.has(viewerId)) return
    this.dropViewer(viewerId)
    try {
      this.onParticipantLeave(viewerId)
    } catch {
      // ignore callback error
    }
  }

  async addViewer(viewerId) {
    this.dropViewer(viewerId)
    const PeerConn = this.RTCPeerConnectionClass || globalThis.RTCPeerConnection
    if (!PeerConn) {
      this.onError('RTCPeerConnection is not available')
      return
    }
    const pc = new PeerConn(this.iceConfig)
    this.pcs.set(viewerId, pc)

    const dc = pc.createDataChannel(DATA_CHANNEL, { ordered: true })
    this.dcs.set(viewerId, dc)

    const reassembler = new ChunkReassembler()
    this.reassemblers.set(viewerId, reassembler)

    dc.addEventListener('message', (e) => {
      try {
        const msg = typeof e.data === 'string' ? JSON.parse(e.data) : e.data
        if (!msg || typeof msg !== 'object') return
        if (msg.type === 'chunk') {
          const parsed = reassembler.addChunkAndParse(msg)
          if (parsed !== null) {
            try {
              this.onParticipantMessage(viewerId, parsed)
            } catch {
              // ignore callback error
            }
          }
        } else {
          try {
            this.onParticipantMessage(viewerId, msg)
          } catch {
            // ignore callback error
          }
        }
      } catch {
        // ignore malformed message
      }
    })

    dc.addEventListener('close', () => {
      // A re-offer to the same viewer replaced this channel: its late close
      // must not drop the new one.
      if (this.dcs.get(viewerId) !== dc) return
      this.handleViewerLeave(viewerId)
    })

    dc.addEventListener('open', () => {
      if (this.latestBytes !== undefined && this.latestBytes !== null) {
        this.sendSnapshot(dc, this.latestBytes)
      }
      if (this.latestAnimation !== undefined && this.latestAnimation !== null) {
        this.sendAnimation(dc, this.latestAnimation)
      }
    })

    const pendingOutgoing = []
    let offerSent = false

    pc.addEventListener('icecandidate', (e) => {
      if (e.candidate) {
        const candidate = typeof e.candidate.toJSON === 'function' ? e.candidate.toJSON() : e.candidate
        if (!offerSent) {
          pendingOutgoing.push(candidate)
        } else {
          this.send({ type: 'candidate', viewerId, candidate })
        }
      }
    })

    let failed = false
    const handleFailure = () => {
      if (failed || this.pcs.get(viewerId) !== pc) return
      failed = true
      this.onWarning('WebRTC connection to viewer failed (ICE failed).')
      this.handleViewerLeave(viewerId)
    }

    pc.addEventListener('connectionstatechange', () => {
      if (pc.connectionState === 'failed') handleFailure()
      else if (pc.connectionState === 'closed' && this.pcs.get(viewerId) === pc) this.handleViewerLeave(viewerId)
    })
    pc.addEventListener('iceconnectionstatechange', () => {
      if (pc.iceConnectionState === 'failed') handleFailure()
    })

    try {
      const offer = await pc.createOffer()
      await pc.setLocalDescription(offer)
      if (this.pcs.get(viewerId) !== pc) return
      this.send({ type: 'offer', viewerId, offer })
      offerSent = true
      for (const candidate of pendingOutgoing) {
        this.send({ type: 'candidate', viewerId, candidate })
      }
    } catch {
      handleFailure()
    }
  }

  dropViewer(viewerId) {
    this.pendingCandidates.delete(viewerId)
    const reassembler = this.reassemblers.get(viewerId)
    if (reassembler) {
      reassembler.clear()
      this.reassemblers.delete(viewerId)
    }
    const dc = this.dcs.get(viewerId)
    const pc = this.pcs.get(viewerId)
    this.dcs.delete(viewerId)
    this.pcs.delete(viewerId)
    if (dc) {
      try { dc.close() } catch {}
    }
    if (pc) {
      try { pc.close() } catch {}
    }
  }

  send(msg) {
    if (this.ws?.readyState === 1) {
      try {
        this.ws.send(JSON.stringify(msg))
      } catch {
        // ignore send error
      }
    }
  }

  /**
   * End the broadcast. `notifyRoom: false` leaves out the room's `close`, so
   * the viewers stay connected to the signalling (for a new host to offer).
   */
  stop({ notifyRoom = true } = {}) {
    if (this.stopped) return
    this.stopped = true
    if (this.connectTimeout) {
      this.timers.clearTimeout(this.connectTimeout)
      this.connectTimeout = null
    }
    if (this.reconnectTimer) {
      this.timers.clearTimeout(this.reconnectTimer)
      this.reconnectTimer = null
    }
    if (this.heartbeatTimer) {
      this.timers.clearInterval(this.heartbeatTimer)
      this.heartbeatTimer = null
    }
    if (typeof window !== 'undefined' && window.removeEventListener) {
      window.removeEventListener('beforeunload', this.beforeUnload)
    }
    this.rejectConnect?.(new Error('Broadcast cancelled.'))
    this.rejectConnect = undefined
    if (notifyRoom) this.send({ type: 'close' })
    for (const id of Array.from(this.pcs.keys())) {
      this.dropViewer(id)
    }
    this.pendingCandidates.clear()
    this.reassemblers.clear()
    if (this.ws) {
      try { this.ws.close() } catch {}
      this.ws = undefined
    }
    this.onStatus('ended')
  }
}

/**
 * A player's side of a room: one connection to the broadcaster.
 *
 * Options beyond the callbacks (all default to the original behaviour):
 *
 *   - `reconnectOnClosed: true`: when the room says it `closed`, report
 *     `onStatus('closed')` and keep reconnecting (with the usual backoff)
 *     instead of `onStatus('ended')` and stopping, so a new broadcaster of the
 *     same room can reach this viewer.
 *   - `onChannelClose()`: the DataChannel to the broadcaster closed (the
 *     viewer also reports `onStatus('reconnecting')` as before).
 *   - `setTimeout`, `clearTimeout`: timers, for tests.
 */
export class Viewer {
  constructor(signalingUrlOrRoomId, maybeRoomIdOrOptions = {}, maybeOptions = {}, maybeFourth = undefined) {
    const opts = parseViewerArgs(signalingUrlOrRoomId, maybeRoomIdOrOptions, maybeOptions, maybeFourth)
    this.signalingUrl = (opts.signalingUrl || DEFAULT_SIGNALING_URL || '').replace(/\/+$/, '')
    this.roomId = opts.roomId || ''
    this.onSnapshot = opts.onSnapshot || (() => {})
    this.onAnimation = opts.onAnimation || (() => {})
    this.onStatus = opts.onStatus || (() => {})
    this.onError = opts.onError || (() => {})
    this.onChannelOpen = opts.onChannelOpen || (() => {})
    this.onChannelClose = opts.onChannelClose || (() => {})
    this.authToken = typeof opts.authToken === 'string' ? opts.authToken.trim() : ''
    this.WebSocketClass = opts.WebSocket || (typeof globalThis !== 'undefined' ? globalThis.WebSocket : undefined)
    this.RTCPeerConnectionClass = opts.RTCPeerConnection || (typeof globalThis !== 'undefined' ? globalThis.RTCPeerConnection : undefined)
    this.reconnectOnClosed = Boolean(opts.reconnectOnClosed)
    this.timers = {
      setTimeout: opts.setTimeout || ((fn, ms) => setTimeout(fn, ms)),
      clearTimeout: opts.clearTimeout || ((id) => clearTimeout(id)),
    }

    this.ws = undefined
    this.pc = undefined
    this.dc = undefined
    this.pendingParticipantSnapshot = null
    this.nextChunkId = 1
    this.optsIceServers = !!opts.iceServers
    this.iceConfig = { iceServers: opts.iceServers || DEFAULT_ICE, bundlePolicy: 'max-bundle' }
    this.pendingCandidates = []
    this.reassembler = new ChunkReassembler()
    this.stopped = false
    this.backoff = 0
    this.reconnectTimer = null
  }

  async start() {
    if (!this.optsIceServers && this.signalingUrl) {
      this.iceConfig = await getIceConfig(this.signalingUrl)
    }
    this.connect()
  }

  connect() {
    this.onStatus(this.backoff === 0 ? 'connecting' : 'reconnecting')
    const extra = this.authToken ? `authToken=${encodeURIComponent(this.authToken)}` : ''
    const url = roomWsUrl(this.signalingUrl, this.roomId, 'viewer', extra)
    const WS = this.WebSocketClass || globalThis.WebSocket
    if (!WS) {
      const err = new Error('WebSocket is not available')
      this.onError(err.message)
      return
    }
    const ws = new WS(url)
    this.ws = ws

    ws.addEventListener('message', async (e) => {
      try {
        const msg = typeof e.data === 'string' ? JSON.parse(e.data) : e.data
        if (msg && typeof msg === 'object') {
          await this.onSignal(msg)
        }
      } catch {
        // ignore malformed signal
      }
    })

    ws.addEventListener('close', () => {
      // A replaced socket's late close must not start a second connection.
      if (this.ws !== ws) return
      this.onWsClose()
    })
    ws.addEventListener('error', () => {
      // ws close handles reconnect
    })
  }

  onWsClose() {
    if (this.stopped) return
    const delay = Math.min(16000, 2000 * 2 ** this.backoff)
    this.backoff++
    this.reconnectTimer = this.timers.setTimeout(() => {
      this.reconnectTimer = null
      if (!this.stopped) this.connect()
    }, delay)
  }

  async onSignal(msg) {
    switch (msg.type) {
      case 'offer':
        this.backoff = 0
        await this.accept(msg.offer)
        break
      case 'candidate':
        if (msg.candidate) await this.addCandidate(msg.candidate)
        break
      case 'closed':
        if (this.reconnectOnClosed) {
          // The broadcaster ended the room; another may open it again. The
          // worker closes this socket next, and `onWsClose` reconnects.
          this.onStatus('closed')
          break
        }
        this.onStatus('ended')
        this.teardown()
        break
    }
  }

  async accept(offer) {
    if (this.pc) {
      try { this.pc.close() } catch {}
    }
    if (this.dc) {
      try { this.dc.close() } catch {}
      this.dc = undefined
    }
    this.reassembler.clear()
    const PeerConn = this.RTCPeerConnectionClass || globalThis.RTCPeerConnection
    if (!PeerConn) {
      this.onError('RTCPeerConnection is not available')
      return
    }
    const pc = new PeerConn(this.iceConfig)
    this.pc = pc

    pc.addEventListener('datachannel', (e) => {
      const dc = e.channel
      this.dc = dc

      const flush = () => {
        this.onStatus('live')
        try {
          this.onChannelOpen()
        } catch {
          // ignore callback error
        }
        this.flushPendingParticipantSnapshot()
      }
      if (dc.readyState === 'open') {
        flush()
      } else {
        dc.addEventListener('open', flush)
      }

      dc.addEventListener('message', (ev) => {
        try {
          const msg = typeof ev.data === 'string' ? JSON.parse(ev.data) : ev.data
          if (msg && typeof msg === 'object') {
            if (msg.type === 'snapshot') {
              const bytes = msg.bytes !== undefined ? msg.bytes : msg.data
              this.onSnapshot(bytes)
              this.onStatus('live')
            } else if (msg.type === 'animation') {
              if (typeof msg.playing === 'boolean') {
                this.onAnimation(msg.playing)
              }
            } else if (msg.type === 'chunk') {
              const full = this.reassembler.addChunk(msg)
              if (full !== null) {
                try {
                  const parsed = JSON.parse(full)
                  if (parsed && typeof parsed === 'object') {
                    if (parsed.type === 'animation') {
                      if (typeof parsed.playing === 'boolean') {
                        this.onAnimation(parsed.playing)
                      }
                    } else {
                      const bytes = parsed.bytes !== undefined ? parsed.bytes : (parsed.data !== undefined ? parsed.data : parsed)
                      this.onSnapshot(bytes)
                      this.onStatus('live')
                    }
                  }
                } catch {
                  // ignore malformed chunk json
                }
              }
            } else if (Array.isArray(msg)) {
              this.onSnapshot(msg)
              this.onStatus('live')
            }
          }
        } catch {
          // ignore malformed frame
        }
      })

      dc.addEventListener('close', () => {
        const current = this.dc === dc
        if (current) this.dc = undefined
        if (!this.stopped) this.onStatus('reconnecting')
        if (current && !this.stopped) {
          try {
            this.onChannelClose()
          } catch {
            // ignore callback error
          }
        }
      })
    })

    const pendingOutgoing = []
    let answerSent = false

    pc.addEventListener('icecandidate', (e) => {
      if (e.candidate) {
        const candidate = typeof e.candidate.toJSON === 'function' ? e.candidate.toJSON() : e.candidate
        if (!answerSent) {
          pendingOutgoing.push(candidate)
        } else {
          this.send({ type: 'candidate', candidate })
        }
      }
    })

    let failed = false
    const handleFailure = () => {
      if (failed) return
      failed = true
      this.onError('WebRTC connection to broadcaster failed (ICE failed).')
    }

    pc.addEventListener('connectionstatechange', () => {
      if (pc.connectionState === 'failed') handleFailure()
    })
    pc.addEventListener('iceconnectionstatechange', () => {
      if (pc.iceConnectionState === 'failed') handleFailure()
    })

    try {
      await pc.setRemoteDescription(offer)
      const queued = this.pendingCandidates
      this.pendingCandidates = []
      for (const c of queued) {
        try {
          await pc.addIceCandidate(c)
        } catch {
          // ignore late candidate
        }
      }

      const answer = await pc.createAnswer()
      await pc.setLocalDescription(answer)
      if (this.pc !== pc) return
      this.send({ type: 'answer', answer })
      answerSent = true
      for (const candidate of pendingOutgoing) {
        this.send({ type: 'candidate', candidate })
      }
    } catch {
      handleFailure()
    }
  }

  async addCandidate(candidate) {
    if (!this.pc || !this.pc.remoteDescription) {
      this.pendingCandidates.push(candidate)
      return
    }
    try {
      await this.pc.addIceCandidate(candidate)
    } catch {
      // ignore late candidate
    }
  }

  flushPendingParticipantSnapshot() {
    if (this.pendingParticipantSnapshot && this.dc && this.dc.readyState === 'open') {
      const snapshot = this.pendingParticipantSnapshot
      this.pendingParticipantSnapshot = null
      this.sendParticipantSnapshot(snapshot)
    }
  }

  sendParticipantSnapshot(snapshot) {
    if (!snapshot) return
    let payload
    if (Array.isArray(snapshot) || snapshot instanceof Uint8Array) {
      payload = {
        type: 'participant_snapshot',
        name: '',
        bytes: normalizeBytes(snapshot),
        thumbnail: null,
        brickCount: 0,
      }
    } else if (typeof snapshot === 'object') {
      payload = {
        name: '',
        thumbnail: null,
        brickCount: 0,
        ...snapshot,
        type: 'participant_snapshot',
        bytes: snapshot.bytes !== undefined ? normalizeBytes(snapshot.bytes) : [],
      }
    } else {
      return
    }

    if (!this.dc || this.dc.readyState !== 'open') {
      this.pendingParticipantSnapshot = payload
      return
    }

    const raw = JSON.stringify(payload)
    if (raw.length <= CHUNK_SIZE) {
      try {
        this.dc.send(raw)
      } catch {
        // ignore send error
      }
      return
    }

    const id = this.nextChunkId++
    if (this.nextChunkId > 0x7fffffff) this.nextChunkId = 1
    const chunks = splitChunks(raw, id, CHUNK_SIZE)
    for (const chunk of chunks) {
      if (this.dc.readyState !== 'open') break
      try {
        this.dc.send(JSON.stringify(chunk))
      } catch {
        break
      }
    }
  }

  push(snapshot) {
    return this.sendParticipantSnapshot(snapshot)
  }

  /**
   * Send a typed message to the broadcaster as is (chunked when large). The
   * broadcaster receives it through `onParticipantMessage`. Returns false
   * when the channel is not open; nothing is queued.
   */
  sendMessage(msg) {
    if (!msg || typeof msg !== 'object') return false
    if (!this.dc || this.dc.readyState !== 'open') return false
    const raw = JSON.stringify(msg)
    try {
      if (raw.length <= CHUNK_SIZE) {
        this.dc.send(raw)
        return true
      }
      const id = this.nextChunkId++
      if (this.nextChunkId > 0x7fffffff) this.nextChunkId = 1
      for (const chunk of splitChunks(raw, id, CHUNK_SIZE)) {
        if (this.dc.readyState !== 'open') return false
        this.dc.send(JSON.stringify(chunk))
      }
      return true
    } catch {
      return false
    }
  }

  send(msg) {
    if (this.ws?.readyState === 1) {
      try {
        this.ws.send(JSON.stringify(msg))
      } catch {
        // ignore send error
      }
    }
  }

  teardown() {
    this.stopped = true
    if (this.reconnectTimer) {
      this.timers.clearTimeout(this.reconnectTimer)
      this.reconnectTimer = null
    }
    this.pendingCandidates = []
    this.reassembler.clear()
    this.pendingParticipantSnapshot = null
    if (this.dc) {
      try { this.dc.close() } catch {}
      this.dc = undefined
    }
    if (this.pc) {
      try { this.pc.close() } catch {}
      this.pc = undefined
    }
    if (this.ws) {
      try { this.ws.close() } catch {}
      this.ws = undefined
    }
  }

  stop() {
    this.teardown()
    this.onStatus('ended')
  }
}
