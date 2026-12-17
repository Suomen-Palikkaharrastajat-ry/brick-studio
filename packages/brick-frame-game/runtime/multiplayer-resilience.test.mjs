// Resilient rooms (`createMultiplayerManager(..., { resilient: true })`):
// reconnect and resume. A fake signalling room stands in for the worker (one
// broadcaster at a time, a second one is refused like the worker's 409) and
// for the DataChannels; a fake clock drives every timer.
import assert from 'node:assert/strict'
import test from 'node:test'
import { MP_TIMING } from './multiplayer.js'
import { MemStorage, createClock, createRoomHub, gone, makePage, openRoom, reloadPage } from './multiplayer-test-hub.mjs'

const seat = (page, slot) => page.state().players.find((p) => p.slot === slot)

test('timing constants keep their order', () => {
  const T = MP_TIMING
  assert.ok(T.HOST_RESUME_WINDOW_MS < T.GRACE_RELOAD_MS, 'a reloaded host comes back before guests give up on it')
  assert.ok(T.HOST_SILENCE_MS >= 3 * T.HOST_PING_MS, 'a guest misses a few pings before it reports the host lost')
  assert.ok(T.GRACE_LEAVE_MS < T.GRACE_UNEXPLAINED_MS && T.GRACE_UNEXPLAINED_MS < T.GRACE_RELOAD_MS)
  assert.ok(T.SUCCESSOR_WINDOW_MS < T.GRACE_LEAVE_MS + T.CANDIDATE_STAGGER_MS, 'the named successor tries before the next candidate')
  assert.ok(T.RECONNECT_GRACE_MS > T.GRACE_RELOAD_MS + T.HOST_RESUME_WINDOW_MS, 'seats outlive a host reload')
  assert.ok(T.SESSION_MAX_AGE_MS > T.RECONNECT_GRACE_MS)
})

test('a guest that drops and comes back gets its seat and finish back', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host, players: [a, b] } = await openRoom(env, clock)
  assert.equal(a.state().mySlot, 2)
  assert.equal(b.state().mySlot, 3)
  a.mgr.sendTelemetry({ pos: [1, 2, 3], rot: [0, 0, 0], speed: 0, progress: 1, finished: true, finishTime: 42.5 })
  await clock.run(200)
  assert.equal(seat(host, 2).finished, true)

  // A's tab reloads: its seat is kept, greyed.
  gone(a)
  await clock.run(200)
  assert.equal(host.state().players.length, 3, 'the seat stays')
  assert.deepEqual(host.conn().seats.map((s) => [s.slot, s.connected]), [[1, true], [2, false], [3, true]])

  const a2 = reloadPage(env, clock, a)
  a2.mgr.resumeOrJoin('ROOMA', 'whatever', '')
  await clock.run(300)
  assert.equal(a2.state().mySlot, 2)
  assert.equal(a2.state().players.find((p) => p.slot === 2).name, 'G1', 'the saved name')
  assert.equal(seat(host, 2).finished, true)
  assert.equal(seat(host, 2).finishTime, 42.5)
  assert.equal(host.conn().seats.every((s) => s.connected), true)
  assert.equal(a2.conn().state, 'connected')
  // A later joiner gets a free seat, not A's.
  const c = makePage(env, clock)
  c.mgr.resumeOrJoin('ROOMA', 'C', 'Raft')
  await clock.run(300)
  assert.equal(c.state().mySlot, 4)
})

test('a dropped seat is freed after the reconnect grace', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host, players } = await openRoom(env, clock)
  gone(players[0])
  await clock.run(MP_TIMING.RECONNECT_GRACE_MS - 1000, 1000)
  assert.equal(host.state().players.length, 3)
  await clock.run(2000)
  assert.deepEqual(host.state().players.map((p) => p.slot), [1, 3])
})

test('a guest reports the host lost after its silence, and found again when it speaks', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host, players: [a] } = await openRoom(env, clock, 1)
  assert.equal(a.conn().state, 'connected')
  assert.equal(a.conn().hostName, 'Host')
  env.hub.frozen.add(env.hub.broadcaster)
  await clock.run(MP_TIMING.HOST_SILENCE_MS - 1000)
  assert.equal(a.conn().state, 'connected')
  await clock.run(1500)
  assert.equal(a.conn().state, 'host_lost')
  assert.equal(a.conn().deadlineMs > clock.now(), true)
  env.hub.frozen.clear()
  await clock.run(MP_TIMING.HOST_PING_MS + 100)
  assert.equal(a.conn().state, 'connected')
  assert.equal(host.conn().state, 'connected')
})

test('a closed room or a closed channel tells the guest at once', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host, players: [a, b] } = await openRoom(env, clock)
  env.hub.broadcaster.crash()
  await clock.run(100)
  const lostAt = clock.now() - 100
  for (const g of [a, b]) assert.equal(g.conn().state, 'host_lost')
  // Each counts down to its own turn to take over.
  assert.equal(a.conn().deadlineMs, lostAt + MP_TIMING.GRACE_UNEXPLAINED_MS)
  assert.equal(b.conn().deadlineMs, lostAt + MP_TIMING.GRACE_UNEXPLAINED_MS + MP_TIMING.CANDIDATE_STAGGER_MS)
  assert.ok(host)
})

test('a guest past its deadline shows no countdown', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { players: [a] } = await openRoom(env, clock, 1)
  // Someone else holds the room and never answers: A's takeover is refused.
  const blocker = env.hub.broadcaster
  blocker.dcs.clear()
  env.hub.frozen.add(blocker)
  await clock.run(MP_TIMING.HOST_SILENCE_MS + 1000)
  assert.equal(a.conn().state, 'host_lost')
  assert.ok(a.conn().deadlineMs > clock.now())
  await clock.run(MP_TIMING.GRACE_UNEXPLAINED_MS + 1000)
  assert.equal(a.conn().state, 'host_lost')
  assert.equal(a.conn().deadlineMs, null)
})

test('a reloading host resumes its room and the guests keep their seats', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host, players: [a, b] } = await openRoom(env, clock)
  host.mgr.sendTelemetry({ pos: [5, 0, 5], rot: [0, 0, 0], speed: 3, progress: 0.5, finished: false })
  b.mgr.sendTelemetry({ pos: [7, 0, 7], rot: [0, 0, 0], speed: 3, progress: 0.75, finished: false })
  await clock.run(1500)

  host.win.emit('pagehide', { persisted: false })
  await clock.run(10)
  gone(host)
  await clock.run(100)
  for (const g of [a, b]) {
    assert.equal(g.conn().state, 'host_lost')
    assert.ok(g.conn().deadlineMs >= clock.now() + MP_TIMING.GRACE_RELOAD_MS - 300, 'reload grace')
  }

  const host2 = reloadPage(env, clock, host)
  // The #room= auto-join and the game's own join both ask for the room.
  host2.mgr.resumeOrJoin('ROOMA', 'Racer 123', '')
  host2.mgr.resumeOrJoin('ROOMA', 'Racer', 'Cutter')
  await clock.run(500)
  assert.equal(host2.state().role, 'host')
  assert.equal(host2.state().mySlot, 1)
  assert.equal(seat(host2, 1).name, 'Host')
  assert.equal(a.state().mySlot, 2)
  assert.equal(b.state().mySlot, 3)
  assert.equal(seat(host2, 3).progress, 0.75, 'progress kept for the rejoining guest')
  assert.equal(a.conn().state, 'connected')
  assert.equal(host2.conn().seats.every((s) => s.connected), true)
  assert.equal(env.hub.starts, 2)
})

test('a reloaded host that cannot get its room back joins it as a player', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host } = await openRoom(env, clock, 1)
  await clock.run(1500)
  const old = env.hub.broadcaster
  // The old socket still holds the room (the worker answers 409).
  old.stopped = true
  const host2 = reloadPage(env, clock, host)
  host2.mgr.resumeOrJoin('ROOMA', 'Host', 'Cutter')
  await clock.run(MP_TIMING.HOST_RESUME_WINDOW_MS - 1000)
  assert.ok(env.hub.refusals >= 3)
  assert.equal(host2.conn().state, 'reconnecting')
  await clock.run(4000)
  // Now a player of the room it hosted. The old page still answers here and
  // holds this player id, so the reloaded tab counts as another tab: a new
  // id and seat, never the live host's.
  assert.equal(host2.state().role, 'player')
  assert.equal(host2.state().mySlot, 3)
  assert.notEqual(host2.mgr.playerId, host.mgr.playerId)
  assert.equal(host2.conn().change, 'rejoined_as_player')
})

test('a join claiming a live seat from another tab gets a fresh id and seat', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host, players: [a] } = await openRoom(env, clock, 1)
  // A duplicated tab: same sessionStorage (player id), different page. (Its
  // copied tab id is replaced by the BroadcastChannel check; this tests the
  // host's own rule for when that check is missing or too slow.)
  const copy = new MemStorage()
  for (const [k, v] of a.storage.map) if (k !== 'brick-mp.tabId') copy.setItem(k, v)
  const dup = makePage(env, clock, { storage: copy })
  dup.mgr.joinRoom('ROOMA', 'Dup', 'Raft')
  await clock.run(300)
  assert.equal(a.state().mySlot, 2)
  assert.equal(dup.state().mySlot, 3)
  assert.notEqual(dup.mgr.playerId, a.mgr.playerId)
  assert.equal(copy.getItem('brick-mp.playerId'), dup.mgr.playerId)
  assert.equal(host.state().players.length, 3)
  // A join claiming the host's own id is not the host either.
  const fake = makePage(env, clock, { storage: new MemStorage() })
  fake.storage.setItem('brick-mp.playerId', host.mgr.playerId)
  const fake2 = makePage(env, clock, { storage: fake.storage })
  fake2.mgr.joinRoom('ROOMA', 'Fake', '')
  await clock.run(300)
  assert.equal(fake2.state().mySlot, 4)
  assert.notEqual(fake2.mgr.playerId, host.mgr.playerId)
})

test('a duplicated tab finds the live tab over BroadcastChannel and takes a new id', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const channels = []
  class FakeBC {
    constructor() {
      this.onmessage = null
      channels.push(this)
    }
    postMessage(data) {
      for (const c of channels) if (c !== this) queueMicrotask(() => c.onmessage?.({ data }))
    }
  }
  const first = makePage(env, clock, { BroadcastChannel: FakeBC })
  await clock.run(MP_TIMING.DUPLICATE_PROBE_MS + 50)
  first.storage.setItem('brick-mp.session.ROOMA', '{}')
  const copy = new MemStorage()
  for (const [k, v] of first.storage.map) copy.setItem(k, v)
  const dup = makePage(env, clock, { storage: copy, BroadcastChannel: FakeBC })
  assert.equal(dup.mgr.playerId, first.mgr.playerId)
  await clock.run(MP_TIMING.DUPLICATE_PROBE_MS + 50)
  assert.notEqual(dup.mgr.playerId, first.mgr.playerId)
  assert.equal(copy.getItem('brick-mp.session.ROOMA'), null, 'the copied room record is dropped')
  assert.equal(first.storage.getItem('brick-mp.session.ROOMA'), '{}')
})

test('the host reports its own signalling reconnecting', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host, players: [a] } = await openRoom(env, clock, 1)
  env.hub.broadcaster.dropSignal()
  await clock.run(100)
  assert.equal(host.conn().state, 'reconnecting')
  assert.equal(a.conn().state, 'connected', 'the channels are fine')
  host.mgr.leaveRoom()
  assert.equal(host.conn().state, 'none')
  assert.equal(host.storage.getItem('brick-mp.session.ROOMA'), null)
})

test('the connection message names the host, the seats and the deadline', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { players: [a] } = await openRoom(env, clock, 1)
  const c = a.conn()
  assert.deepEqual(Object.keys(c).sort(), ['change', 'changeName', 'deadlineMs', 'hostName', 'hostSlot', 'role', 'roomId', 'seats', 'state'])
  assert.equal(c.roomId, 'ROOMA')
  assert.equal(c.role, 'player')
  assert.equal(c.hostSlot, 1)
  assert.equal(c.deadlineMs, null)
  assert.deepEqual(c.seats, [{ slot: 1, name: 'Host', connected: true }, { slot: 2, name: 'G1', connected: true }])
})

test('a reloaded guest whose old channel still looks open gets its own seat back', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host, players: [a, b] } = await openRoom(env, clock)
  // The old page vanished without closing its connection (the host's channel
  // stays 'open' until ICE consent times out).
  const old = env.hub.viewers.get('v1')
  old.stopped = true
  env.hub.viewers.delete('v1')
  const a2 = reloadPage(env, clock, a)
  a2.mgr.resumeOrJoin('ROOMA', 'G1', 'Boat1')
  // The host waits for the old channel's next ping; none comes.
  await clock.run(MP_TIMING.HOST_PING_MS + 1500)
  assert.equal(a2.state().mySlot, 2)
  assert.equal(a2.mgr.playerId, a.mgr.playerId)
  assert.equal(env.hub.broadcaster.dcs.has('v1'), false, 'the old channel is dropped')
  assert.equal(host.state().players.length, 3)
  assert.equal(b.state().mySlot, 3)
})

test('a guest that leaves on purpose frees its seat at once', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host, players: [a] } = await openRoom(env, clock)
  a.mgr.leaveRoom()
  await clock.run(500)
  assert.deepEqual(host.state().players.map((p) => p.slot), [1, 3])
  assert.equal(a.state().roomId, '')
})

test('a guest of an older host (no pings) does not report it lost for its silence', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const a = makePage(env, clock)
  const old = new env.FakeBroadcaster('', { onParticipantMessage: () => {}, onParticipantLeave: () => {} })
  await old.start()
  a.mgr.joinRoom('OLD1', 'A', '')
  await clock.run(100)
  old.sendTo('v1', { type: 'room_state', roomId: 'OLD1', status: 'lobby', countdown: 3, players: [{ slot: 1, id: 'host', name: 'Host' }], targetViewerId: 'v1', assignedSlot: 2 })
  await clock.run(100)
  assert.equal(a.conn().state, 'connected')
  await clock.run(MP_TIMING.HOST_SILENCE_MS * 3)
  assert.equal(a.conn().state, 'connected')
})

test('a second live tab with the very same ids gets its own seat, not the first tab\'s', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host, players: [a] } = await openRoom(env, clock, 1)
  // Both tabs share player id and tab id (the BroadcastChannel check failed).
  const copy = new MemStorage()
  for (const [k, v] of a.storage.map) copy.setItem(k, v)
  const dup = makePage(env, clock, { storage: copy })
  dup.mgr.joinRoom('ROOMA', 'Dup', 'Raft')
  await clock.run(MP_TIMING.HOST_PING_MS * 3)
  assert.equal(a.state().mySlot, 2)
  assert.equal(dup.state().mySlot, 3)
  assert.notEqual(dup.mgr.playerId, a.mgr.playerId)
  await clock.run(MP_TIMING.HOST_PING_MS * 5)
  assert.equal(a.state().mySlot, 2, 'no ping-pong')
  assert.equal(dup.state().mySlot, 3)
  assert.equal(host.conn().seats.every((st) => st.connected), true)
})
