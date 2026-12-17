// Broadcaster / Viewer behaviour with fake WebSockets, peer connections and
// timers: stale close events, the opt-in reconnect of a broadcaster, and the
// defaults brick-city's city-sync.js relies on.
import assert from 'node:assert/strict'
import test from 'node:test'
import { Broadcaster, Viewer, roomWsUrl } from './share.js'

const tick = () => new Promise((resolve) => setTimeout(resolve, 0))

async function settle(rounds = 10) {
  for (let i = 0; i < rounds; i++) await tick()
}

class Emitter {
  constructor() {
    this.listeners = new Map()
  }
  addEventListener(type, fn) {
    if (!this.listeners.has(type)) this.listeners.set(type, [])
    this.listeners.get(type).push(fn)
  }
  removeEventListener(type, fn) {
    const list = this.listeners.get(type) || []
    this.listeners.set(type, list.filter((f) => f !== fn))
  }
  emit(type, event = {}) {
    for (const fn of [...(this.listeners.get(type) || [])]) fn(event)
  }
}

function fakeTimers() {
  let t = 0
  let nextId = 1
  const pending = new Map()
  return {
    setTimeout(fn, ms) {
      const id = nextId++
      pending.set(id, { fn, at: t + ms })
      return id
    },
    clearTimeout(id) {
      pending.delete(id)
    },
    setInterval(fn, ms) {
      const id = nextId++
      const run = () => {
        pending.set(id, { fn: () => { run(); fn() }, at: t + ms })
      }
      run()
      return id
    },
    clearInterval(id) {
      pending.delete(id)
    },
    advance(ms) {
      const end = t + ms
      for (;;) {
        let next = null
        for (const [id, p] of pending) if (p.at <= end && (!next || p.at < next[1].at)) next = [id, p]
        if (!next) break
        pending.delete(next[0])
        t = next[1].at
        next[1].fn()
      }
      t = end
    },
    get size() {
      return pending.size
    },
  }
}

function fakeNet() {
  const sockets = []
  const pcs = []

  class FakeWS extends Emitter {
    constructor(url) {
      super()
      this.url = url
      this.readyState = 0
      this.sent = []
      sockets.push(this)
    }
    send(data) {
      this.sent.push(data)
    }
    close() {
      if (this.readyState === 3) return
      this.readyState = 3
      this.emit('close')
    }
    open() {
      this.readyState = 1
      this.emit('open')
    }
    receive(msg) {
      this.emit('message', { data: JSON.stringify(msg) })
    }
    drop() {
      this.readyState = 3
      this.emit('close')
    }
  }

  class FakeDC extends Emitter {
    constructor(label) {
      super()
      this.label = label
      this.readyState = 'connecting'
      this.sent = []
    }
    send(data) {
      this.sent.push(data)
    }
    open() {
      this.readyState = 'open'
      this.emit('open')
    }
    close() {
      if (this.readyState === 'closed') return
      this.readyState = 'closed'
      // Real channels report their close asynchronously.
      queueMicrotask(() => this.emit('close'))
    }
  }

  class FakePC extends Emitter {
    constructor() {
      super()
      this.connectionState = 'new'
      this.iceConnectionState = 'new'
      this.remoteDescription = null
      this.dcs = []
      pcs.push(this)
    }
    createDataChannel(label) {
      const dc = new FakeDC(label)
      this.dcs.push(dc)
      return dc
    }
    async createOffer() {
      return { type: 'offer', sdp: 'o' }
    }
    async createAnswer() {
      return { type: 'answer', sdp: 'a' }
    }
    async setLocalDescription() {}
    async setRemoteDescription(desc) {
      this.remoteDescription = desc
    }
    async addIceCandidate() {}
    close() {
      if (this.connectionState === 'closed') return
      this.connectionState = 'closed'
      queueMicrotask(() => this.emit('connectionstatechange'))
    }
  }

  return { sockets, pcs, FakeWS, FakePC }
}

function makeBroadcaster(net, timers, extra = {}) {
  const log = { status: [], errors: [], leaves: [] }
  const b = new Broadcaster('http://signal.invalid', {
    roomId: 'ROOM1',
    iceServers: [],
    WebSocket: net.FakeWS,
    RTCPeerConnection: net.FakePC,
    onStatus: (s) => log.status.push(s),
    onError: (e) => log.errors.push(e),
    onParticipantLeave: (id) => log.leaves.push(id),
    ...timers,
    ...extra,
  })
  return { b, log }
}

async function startBroadcaster(net, timers, extra) {
  const made = makeBroadcaster(net, timers, extra)
  const started = made.b.start()
  net.sockets.at(-1).open()
  await started
  return made
}

const sentTypes = (ws) => ws.sent.map((raw) => { try { return JSON.parse(raw).type } catch { return raw } })

test('roomWsUrl adds extra query parameters after the role', () => {
  assert.equal(roomWsUrl('https://s.example', 'ABC', 'broadcaster'), 'wss://s.example/room/ABC?role=broadcaster')
  assert.equal(roomWsUrl('https://s.example', 'ABC', 'broadcaster', 'takeover=1'), 'wss://s.example/room/ABC?role=broadcaster&takeover=1')
})

test('a stale DataChannel or peer close does not drop the re-offered viewer', async () => {
  const net = fakeNet()
  const timers = fakeTimers()
  const { b, log } = await startBroadcaster(net, timers)
  const ws = net.sockets[0]
  ws.receive({ type: 'viewer_join', viewerId: 'v1' })
  await settle()
  const firstDc = b.dcs.get('v1')
  const firstPc = b.pcs.get('v1')
  // The same viewer is offered again (e.g. the worker replays viewer_join).
  ws.receive({ type: 'viewer_join', viewerId: 'v1' })
  await settle()
  const secondDc = b.dcs.get('v1')
  assert.notEqual(secondDc, firstDc)
  // The replaced channel and connection report their close late.
  firstDc.emit('close')
  firstPc.connectionState = 'closed'
  firstPc.emit('connectionstatechange')
  firstPc.connectionState = 'failed'
  firstPc.emit('connectionstatechange')
  await settle()
  assert.equal(b.dcs.get('v1'), secondDc)
  assert.deepEqual(log.leaves, [])
  // The current channel's close still drops the viewer.
  secondDc.readyState = 'closed'
  secondDc.emit('close')
  assert.deepEqual(log.leaves, ['v1'])
  b.stop()
})

test('a replaced viewer socket closing late starts no second connection', async () => {
  const net = fakeNet()
  const timers = fakeTimers()
  const v = new Viewer('http://signal.invalid', 'ROOM1', {
    iceServers: [],
    WebSocket: net.FakeWS,
    RTCPeerConnection: net.FakePC,
    ...timers,
  })
  await v.start()
  const first = net.sockets[0]
  first.drop()
  timers.advance(2000)
  assert.equal(net.sockets.length, 2)
  // The first socket reports its close again: nothing happens.
  first.emit('close')
  timers.advance(60000)
  assert.equal(net.sockets.length, 2)
  v.stop()
})

test('reconnect: true keeps the DataChannels through a signalling drop', async () => {
  const net = fakeNet()
  const timers = fakeTimers()
  const { b, log } = await startBroadcaster(net, timers, { reconnect: true, closeOnUnload: false })
  const ws = net.sockets[0]
  ws.receive({ type: 'viewer_join', viewerId: 'v1' })
  await settle()
  const dc = b.dcs.get('v1')
  dc.open()
  assert.equal(b.openChannelCount(), 1)

  ws.drop()
  assert.deepEqual(log.status, ['connecting', 'live', 'reconnecting'])
  assert.equal(b.stopped, false)
  assert.equal(b.dcs.get('v1'), dc)
  assert.equal(dc.readyState, 'open')
  assert.equal(sentTypes(ws).includes('close'), false)
  assert.deepEqual(log.errors, [])

  // The first retry fails, the second gets through.
  timers.advance(500)
  assert.equal(net.sockets.length, 2)
  net.sockets[1].drop()
  timers.advance(1000)
  assert.equal(net.sockets.length, 3)
  const ws3 = net.sockets[2]
  ws3.open()
  assert.deepEqual(ws3.sent, ['ping'], 'a keep-alive at once on the new socket')
  assert.equal(log.status.at(-1), 'live')
  assert.equal(b.reconnecting, false)
  // The worker re-announces the viewer: its open channel is kept, not re-offered.
  const pcsBefore = net.pcs.length
  ws3.receive({ type: 'viewer_join', viewerId: 'v1' })
  ws3.receive({ type: 'viewer_join', viewerId: 'v2' })
  await settle()
  assert.equal(b.dcs.get('v1'), dc)
  assert.equal(net.pcs.length, pcsBefore + 1)
  // Keep-alive pings go to the live socket.
  timers.advance(10000)
  assert.ok(ws3.sent.includes('ping'))
  b.stop({ notifyRoom: false })
  assert.equal(timers.size, 0)
})

test('stop({ notifyRoom: false }) does not close the room', async () => {
  const net = fakeNet()
  const timers = fakeTimers()
  const { b, log } = await startBroadcaster(net, timers)
  const ws = net.sockets[0]
  b.stop({ notifyRoom: false })
  assert.equal(sentTypes(ws).includes('close'), false)
  assert.equal(log.status.at(-1), 'ended')

  const other = await startBroadcaster(net, timers)
  const ws2 = net.sockets.at(-1)
  other.b.stop()
  assert.deepEqual(sentTypes(ws2), ['close'])
})

test('defaults are unchanged: a dropped broadcaster ends, a closed room ends the viewer', async () => {
  const net = fakeNet()
  const timers = fakeTimers()
  const { b, log } = await startBroadcaster(net, timers)
  assert.equal(b.heartbeatMs, 0)
  assert.equal(net.sockets[0].url.includes('takeover'), false)
  net.sockets[0].receive({ type: 'viewer_join', viewerId: 'v1' })
  await settle()
  net.sockets[0].drop()
  assert.equal(b.stopped, true)
  assert.deepEqual(log.status, ['connecting', 'live', 'ended'])
  assert.deepEqual(log.errors, ['Connection to signaling service lost.'])
  assert.equal(b.dcs.size, 0)
  timers.advance(60000)
  assert.equal(net.sockets.length, 1, 'no reconnect')

  const status = []
  const v = new Viewer('http://signal.invalid', 'ROOM1', {
    iceServers: [],
    WebSocket: net.FakeWS,
    RTCPeerConnection: net.FakePC,
    onStatus: (s) => status.push(s),
    ...timers,
  })
  await v.start()
  const vws = net.sockets.at(-1)
  vws.receive({ type: 'closed' })
  await settle()
  assert.deepEqual(status, ['connecting', 'ended'])
  assert.equal(v.stopped, true)
  timers.advance(60000)
  assert.equal(net.sockets.at(-1), vws, 'no reconnect')
})

test('reconnectOnClosed: true keeps a viewer waiting for a new broadcaster', async () => {
  const net = fakeNet()
  const timers = fakeTimers()
  const status = []
  let channelCloses = 0
  const v = new Viewer('http://signal.invalid', 'ROOM1', {
    iceServers: [],
    WebSocket: net.FakeWS,
    RTCPeerConnection: net.FakePC,
    reconnectOnClosed: true,
    onStatus: (s) => status.push(s),
    onChannelClose: () => channelCloses++,
    ...timers,
  })
  await v.start()
  const ws = net.sockets.at(-1)
  ws.open()
  ws.receive({ type: 'offer', offer: { type: 'offer', sdp: 'o' } })
  await settle()
  const dc = new (net.pcs.at(-1).createDataChannel('state').constructor)('state')
  net.pcs.at(-1).emit('datachannel', { channel: dc })
  dc.open()
  assert.equal(status.at(-1), 'live')

  ws.receive({ type: 'closed' })
  dc.readyState = 'closed'
  dc.emit('close')
  ws.drop()
  await settle()
  assert.equal(v.stopped, false)
  assert.ok(status.includes('closed'))
  assert.equal(status.includes('ended'), false)
  assert.equal(channelCloses, 1)
  timers.advance(2000)
  assert.equal(net.sockets.length, 2, 'reconnected to the room')
  v.stop()
})

test('a reconnect socket that never opens is given up on and retried', async () => {
  const net = fakeNet()
  const timers = fakeTimers()
  const { b } = await startBroadcaster(net, timers, { reconnect: true })
  net.sockets[0].drop()
  timers.advance(500)
  assert.equal(net.sockets.length, 2)
  // The new socket hangs (never opens, never closes).
  timers.advance(15000)
  assert.equal(net.sockets[1].readyState, 3, 'the hanging socket is closed')
  timers.advance(1000)
  assert.equal(net.sockets.length, 3, 'and another attempt made')
  net.sockets[2].open()
  assert.equal(b.reconnecting, false)
  b.stop({ notifyRoom: false })
  assert.equal(timers.size, 0)
})
