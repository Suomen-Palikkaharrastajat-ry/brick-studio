// Host migration of resilient rooms: a lost host's room is taken over by the
// first connected player (or the successor a leaving host named); a second
// candidate is refused like the worker's 409 and rejoins; a superseded host
// becomes a guest without closing the room.
import assert from 'node:assert/strict'
import test from 'node:test'
import { MP_TIMING } from './multiplayer.js'
import { createClock, createRoomHub, gone, openRoom, reloadPage } from './multiplayer-test-hub.mjs'

const hostStates = (page) => page.states.filter((s) => s.role === 'host')

test('the first player in line takes a lost host\'s room over and keeps its seat', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host, players: [a, b] } = await openRoom(env, clock)
  const startsBefore = env.hub.starts
  gone(host)
  await clock.run(100)
  assert.equal(a.conn().state, 'host_lost')
  await clock.run(MP_TIMING.GRACE_UNEXPLAINED_MS - 500)
  assert.equal(a.state().role, 'player', 'nobody takes over before the grace')
  await clock.run(1000)
  assert.equal(a.state().role, 'host')
  assert.equal(a.state().mySlot, 2)
  assert.equal(a.conn().change, 'became_host')
  assert.equal(a.conn().hostSlot, 2)
  assert.equal(b.state().role, 'player')
  assert.equal(b.state().mySlot, 3, 'the others keep their seats')
  assert.equal(b.conn().state, 'connected')
  assert.equal(b.conn().change, 'host_changed')
  assert.equal(b.conn().changeName, 'G1')
  assert.equal(b.conn().hostSlot, 2)
  // The old host's seat waits (greyed) for its return.
  assert.deepEqual(a.conn().seats.map((s) => [s.slot, s.connected]), [[1, false], [2, true], [3, true]])
  assert.equal(env.hub.starts - startsBefore, 1, 'the second in line never tried')
  await clock.run(MP_TIMING.CANDIDATE_STAGGER_MS * 2)
  assert.equal(b.state().role, 'player')
  assert.equal(env.hub.closes, 0)

  // The original host reloads: its room is taken, so it rejoins in seat 1.
  const back = reloadPage(env, clock, host)
  back.mgr.resumeOrJoin('ROOMA', 'Host', 'Cutter')
  await clock.run(MP_TIMING.HOST_RESUME_WINDOW_MS + 3000)
  assert.equal(back.state().role, 'player')
  assert.equal(back.state().mySlot, 1)
  assert.equal(back.conn().change, 'rejoined_as_player')
  assert.equal(back.conn().changeName, 'G1')
  assert.equal(a.state().role, 'host')
  assert.equal(a.conn().seats.every((s) => s.connected), true)
})

test('a leaving host hands the room to its named successor at once', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host, players: [a, b] } = await openRoom(env, clock)
  host.mgr.leaveRoom()
  assert.equal(host.state().roomId, '')
  await clock.run(1500)
  assert.equal(a.state().role, 'host', 'the successor took over')
  assert.equal(b.state().role, 'player')
  assert.equal(b.conn().state, 'connected')
  assert.equal(b.state().mySlot, 3)
  assert.equal(env.hub.closes, 0, 'the room was never closed')
  assert.equal(host.storage.getItem('brick-mp.session.ROOMA'), null)
  // The old host left on purpose: no seat is kept for it.
  assert.deepEqual(a.state().players.map((p) => p.slot), [2, 3])
  assert.ok(b.states.every((st) => st.role === 'player'))
})

test('a host leaving an empty room closes it', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host } = await openRoom(env, clock, 0)
  host.mgr.leaveRoom()
  await clock.run(500)
  assert.equal(env.hub.closes, 1)
})

test('of two candidates racing, one wins and the other rejoins it', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host, players: [a, b] } = await openRoom(env, clock)
  let release
  env.hub.gate = new Promise((resolve) => { release = resolve })
  gone(host)
  // A starts at the end of the grace; its start hangs, so B starts too.
  await clock.run(MP_TIMING.GRACE_UNEXPLAINED_MS + MP_TIMING.CANDIDATE_STAGGER_MS + 500)
  assert.equal(a.conn().state, 'migrating')
  assert.equal(b.conn().state, 'migrating')
  env.hub.gate = null
  release()
  await clock.run(1000)
  assert.equal(env.hub.refusals, 1)
  assert.equal(a.state().role, 'host')
  assert.equal(b.state().role, 'player')
  assert.ok(b.states.every((st) => st.role === 'player'), 'the loser never showed itself as host')
  assert.equal(b.conn().state, 'connected')
  assert.equal(b.state().mySlot, 3)
  // B does not try again later.
  await clock.run(MP_TIMING.CANDIDATE_STAGGER_MS * 4)
  assert.equal(b.state().role, 'player')
  assert.equal(env.hub.refusals, 1)
})

test('a host whose signalling fails while another took over becomes a guest without closing the room', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host, players: [a, b] } = await openRoom(env, clock)
  // The host's network goes: signalling and channels.
  env.hub.broadcaster.dropSignal(true)
  await clock.run(100)
  assert.equal(host.conn().state, 'reconnecting')
  await clock.run(MP_TIMING.DEMOTE_AFTER_MS + 1000)
  assert.equal(host.state().role, 'host', 'still the host in Elm until a room state says otherwise')
  await clock.run(MP_TIMING.GRACE_UNEXPLAINED_MS)
  assert.equal(a.state().role, 'host')
  assert.equal(host.state().role, 'player')
  assert.equal(host.state().mySlot, 1)
  assert.ok(host.conns.some((c) => c.change === 'rejoined_as_player' && c.changeName === 'G1'))
  assert.equal(b.conn().state, 'connected')
  assert.equal(env.hub.closes, 0)
})

test('a lobby host with no guests rides out a long signalling drop as host', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host } = await openRoom(env, clock, 0)
  const b = env.hub.broadcaster
  const starts = env.hub.starts
  b.dropSignal(true)
  await clock.run(MP_TIMING.DEMOTE_AFTER_MS + 2000)
  assert.equal(host.state().role, 'host')
  assert.equal(host.conn().state, 'reconnecting')
  assert.equal(env.hub.starts, starts, 'no demotion, no new connection')
  b.reconnectSignal()
  await clock.run(100)
  assert.equal(host.conn().state, 'connected')
  assert.ok(host.states.every((st) => st.role === 'host'))
})

test('a refused candidate does not cut an offer in progress, and gives up after a few tries', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host, players: [a] } = await openRoom(env, clock, 1)
  // Another page holds the room but never reaches A (a stuck host).
  const blocker = env.hub.broadcaster
  env.hub.frozen.add(blocker)
  blocker.connectViewer = () => {}
  gone(host)
  env.hub.broadcaster = blocker
  await clock.run(MP_TIMING.GRACE_UNEXPLAINED_MS + 500)
  assert.equal(env.hub.refusals, 1)
  assert.equal(a.state().role, 'player')
  // An offer is being connected to A's new viewer: no retry cuts it.
  const v = Array.from(env.hub.viewers.values()).at(-1)
  v.pc = { connectionState: 'connecting' }
  const starts = env.hub.starts
  await clock.run(MP_TIMING.CANDIDATE_STAGGER_MS * 4, 500)
  assert.equal(env.hub.starts, starts)
  assert.equal(env.hub.viewers.get(v.viewerId), v, 'the viewer is kept')
  // The offer failed (ICE): retries go on, a bounded number, then it waits.
  v.pc.connectionState = 'failed'
  await clock.run(MP_TIMING.CANDIDATE_STAGGER_MS * 40, 1000)
  assert.ok(env.hub.refusals > 1, 'a failed offer does not block the retries')
  assert.ok(env.hub.refusals <= 1 + MP_TIMING.MAX_TAKEOVER_RETRIES)
  const refusals = env.hub.refusals
  await clock.run(MP_TIMING.CANDIDATE_STAGGER_MS * 40, 1000)
  assert.equal(env.hub.refusals, refusals)
  assert.equal(a.conn().state, 'host_lost')
  assert.ok(a.states.every((st) => st.role === 'player'))
})

test('a race in progress goes on after a handoff; a countdown restarts', async () => {
  {
    const env = createRoomHub()
    const clock = createClock()
    const { host, players: [a] } = await openRoom(env, clock)
    host.mgr.startCountdown()
    await clock.run(4000)
    assert.equal(a.state().status, 'in_race')
    gone(host)
    await clock.run(MP_TIMING.GRACE_UNEXPLAINED_MS + 1000)
    assert.equal(a.state().role, 'host')
    assert.ok(hostStates(a).every((s) => s.status === 'in_race'))
  }
  {
    const env = createRoomHub()
    const clock = createClock()
    const { host, players: [a] } = await openRoom(env, clock)
    host.mgr.startCountdown()
    await clock.run(1000)
    assert.equal(a.state().status, 'countdown')
    gone(host)
    await clock.run(MP_TIMING.GRACE_UNEXPLAINED_MS + 100)
    const first = hostStates(a)[0]
    assert.equal(first.status, 'countdown')
    assert.equal(first.countdown, 3)
    await clock.run(4000)
    assert.equal(a.state().status, 'in_race')
  }
})

test('a frozen host that saw its channels close before its signalling still steps down', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host, players: [a, b] } = await openRoom(env, clock)
  const old = env.hub.broadcaster
  // The channels close first: the host marks every guest seat dropped...
  const ids = Array.from(old.dcs.keys())
  old.closeLinks()
  for (const id of ids) old.opts.onParticipantLeave(id)
  await clock.run(100)
  assert.ok(host.conn().seats.filter((st) => st.slot !== 1).every((st) => !st.connected))
  // ...and only then its signalling is replaced.
  old.dropSignal()
  await clock.run(MP_TIMING.GRACE_UNEXPLAINED_MS + MP_TIMING.DEMOTE_AFTER_MS)
  assert.equal(a.state().role, 'host')
  assert.equal(host.state().role, 'player')
  assert.equal(host.state().mySlot, 1)
  assert.equal(b.conn().state, 'connected')
})

test('leaving while taking the room over ends it quietly: no room, no further takeover', async () => {
  const env = createRoomHub()
  const clock = createClock()
  const { host, players: [a, b] } = await openRoom(env, clock)
  let release
  env.hub.gate = new Promise((resolve) => { release = resolve })
  gone(host)
  await clock.run(MP_TIMING.GRACE_UNEXPLAINED_MS + 500)
  assert.equal(a.conn().state, 'migrating')
  // Continue solo (or Leave) mid-takeover.
  a.mgr.leaveRoom()
  assert.equal(a.state().roomId, '', 'Elm hears of no room')
  assert.equal(a.state().role, '')
  assert.equal(a.conn().state, 'none')
  const statesAfterLeave = a.states.length
  const connsAfterLeave = a.conns.length
  env.hub.gate = null
  release()
  await clock.run(MP_TIMING.CANDIDATE_STAGGER_MS * 40, 1000)
  assert.equal(a.states.length, statesAfterLeave, 'the cancelled takeover says nothing')
  assert.equal(a.conns.length, connsAfterLeave)
  assert.equal(b.state().role, 'host', 'the next in line takes the room')
  assert.equal(b.conn().state, 'connected')
})
