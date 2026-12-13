import assert from 'node:assert/strict'
import test from 'node:test'
import {
  STICK_DEADZONE,
  TRIGGER_DEADZONE,
  deadzoneStick,
  neutralState,
  readStandardGamepad,
  readTrigger,
  scrollCursorIntoView,
  selectGamepads,
  setupGamepad,
  stateChanged,
  watchGamepadCursor,
} from './gamepad.js'

function makeStandardPad({
  index = 0,
  connected = true,
  mapping = 'standard',
  axes = [0, 0, 0, 0],
  pressed = [],
  values = {},
  buttonCount = 16,
} = {}) {
  const pressedSet = new Set(pressed)
  const buttons = Array.from({ length: buttonCount }, (_, i) => {
    const isPressed = pressedSet.has(i)
    const val = typeof values[i] === 'number' ? values[i] : isPressed ? 1 : 0
    return { pressed: isPressed || val > 0.5, value: val }
  })
  return { index, connected, mapping, axes, buttons }
}

function createFakeEnv(initialPads = []) {
  const winListeners = new Map()
  const docListeners = new Map()
  const frameQueue = []
  let nextFrameId = 1
  let currentPads = initialPads
  let unlocked = 0
  const sent = []

  const win = {
    addEventListener(type, fn) {
      if (!winListeners.has(type)) winListeners.set(type, new Set())
      winListeners.get(type).add(fn)
    },
    removeEventListener(type, fn) {
      winListeners.get(type)?.delete(fn)
    },
    emit(type, evt = {}) {
      for (const fn of winListeners.get(type) ?? []) fn(evt)
    },
  }

  const doc = {
    visibilityState: 'visible',
    addEventListener(type, fn) {
      if (!docListeners.has(type)) docListeners.set(type, new Set())
      docListeners.get(type).add(fn)
    },
    removeEventListener(type, fn) {
      docListeners.get(type)?.delete(fn)
    },
    emit(type, evt = {}) {
      for (const fn of docListeners.get(type) ?? []) fn(evt)
    },
  }

  const nav = {
    getGamepads: () => currentPads,
  }

  const ports = {
    gamepadState: {
      send(s) {
        sent.push(s)
      },
    },
  }

  const audioEngine = {
    unlock() {
      unlocked += 1
    },
  }

  const requestFrame = (cb) => {
    const id = nextFrameId++
    frameQueue.push({ id, cb, cancelled: false })
    return id
  }

  const cancelFrame = (id) => {
    const item = frameQueue.find((f) => f.id === id)
    if (item) item.cancelled = true
  }

  const flushFrame = () => {
    const next = frameQueue.shift()
    if (next && !next.cancelled) next.cb()
  }

  return {
    win,
    doc,
    nav,
    ports,
    audioEngine,
    requestFrame,
    cancelFrame,
    flushFrame,
    frameQueue,
    sent,
    getUnlocked: () => unlocked,
    setPads: (pads) => {
      currentPads = pads
    },
  }
}

test('deadzoneStick zeroes inputs within radial deadzone and rescales smoothly beyond', () => {
  assert.deepEqual(deadzoneStick(0.08, -0.09), { x: 0, y: 0 })
  assert.deepEqual(deadzoneStick(STICK_DEADZONE, 0), { x: 0, y: 0 })

  const half = STICK_DEADZONE + (1 - STICK_DEADZONE) * 0.5
  const res = deadzoneStick(half, 0)
  assert.ok(Math.abs(res.x - 0.5) < 1e-9)
  assert.equal(res.y, 0)

  const corner = deadzoneStick(1, 1)
  assert.ok(Math.hypot(corner.x, corner.y) <= 1 + 1e-9)
})

test('readTrigger applies deadzone and handles digital fallback', () => {
  assert.equal(readTrigger(null), 0)
  assert.equal(readTrigger({ pressed: false, value: TRIGGER_DEADZONE }), 0)
  const mid = TRIGGER_DEADZONE + (1 - TRIGGER_DEADZONE) * 0.5
  assert.ok(Math.abs(readTrigger({ pressed: true, value: mid }) - 0.5) < 1e-9)
  assert.equal(readTrigger({ pressed: true, value: 0 }), 1)
})

test('selectGamepads filters phantom HID entries and prioritizes standard mapping', () => {
  const phantom = { index: 0, connected: true, mapping: '', axes: [0], buttons: [{ pressed: false, value: 0 }] }
  const disconnected = makeStandardPad({ index: 1, connected: false })
  const nonStd = makeStandardPad({ index: 2, mapping: '', buttonCount: 10 })
  const xbox1 = makeStandardPad({ index: 3, mapping: 'standard' })
  const xbox2 = makeStandardPad({ index: 4, mapping: 'standard' })

  const selected = selectGamepads([null, phantom, disconnected, nonStd, xbox1, xbox2], 2)
  assert.deepEqual(
    selected.map((p) => p.index),
    [3, 4],
  )
})

test('readStandardGamepad maps Xbox buttons, triggers and sticks', () => {
  const pad = makeStandardPad({
    axes: [0.575, -0.575, 0.05, 1],
    pressed: [0, 3, 4, 9, 10, 11, 12, 14],
    values: { 6: 0.54, 7: 1 },
  })
  const state = readStandardGamepad(pad, 0)
  assert.equal(state.slot, 0)
  assert.equal(state.connected, true)
  assert.ok(state.leftX > 0.3 && state.leftX < 0.7)
  assert.ok(state.leftY < -0.3 && state.leftY > -0.7)
  assert.ok(Math.abs(state.lt - 0.5) < 1e-9)
  assert.equal(state.rt, 1)
  assert.equal(state.a, true)
  assert.equal(state.b, false)
  assert.equal(state.y, true)
  assert.equal(state.lb, true)
  assert.equal(state.start, true)
  assert.equal(state.l3, true)
  assert.equal(state.r3, true)
  assert.equal(state.dpadUp, true)
  assert.equal(state.dpadLeft, true)
})

test('stateChanged suppresses sub-epsilon jitter but always sends return to exact zero', () => {
  const s1 = { ...neutralState(0, true), leftX: 0.5 }
  const s2 = { ...neutralState(0, true), leftX: 0.505 }
  assert.equal(stateChanged(s1, s2), false)

  const nearZero = { ...neutralState(0, true), leftX: 0.004 }
  const exactZero = neutralState(0, true)
  assert.equal(stateChanged(nearZero, exactZero), true)
  assert.equal(stateChanged(exactZero, nearZero), true)
})

test('setupGamepad handles Safari delayed activation, onFirstConnect, audio unlock, blur, visibility and disconnect', () => {
  const env = createFakeEnv([])
  let firstConnectCalls = 0
  const gp = setupGamepad(env.ports, {
    win: env.win,
    nav: env.nav,
    doc: env.doc,
    audioEngine: env.audioEngine,
    onFirstConnect: () => {
      firstConnectCalls += 1
    },
    idlePollMs: 0,
    requestFrame: env.requestFrame,
    cancelFrame: env.cancelFrame,
  })

  // No pads initially -> nothing sent and no rAF scheduled
  assert.equal(env.sent.length, 0)
  assert.equal(env.frameQueue.length, 0)
  assert.equal(firstConnectCalls, 0)

  // Safari activates gamepad on first button press (e.g. A held on wakeup)
  env.setPads([makeStandardPad({ pressed: [0] })])
  gp.poll()

  assert.equal(firstConnectCalls, 1)
  assert.equal(env.sent.length, 1)
  assert.equal(env.sent[0].connected, true)
  assert.equal(env.sent[0].a, true)
  assert.equal(env.getUnlocked(), 1)
  assert.equal(env.frameQueue.length, 1)

  // Window blur neutralizes held button while staying connected and stops rAF
  env.win.emit('blur')
  assert.equal(env.sent.length, 2)
  assert.equal(env.sent[1].connected, true)
  assert.equal(env.sent[1].a, false)
  assert.equal(env.frameQueue[0].cancelled, true)

  // Focus resumes polling; button still held triggers update
  env.win.emit('focus')
  assert.equal(env.sent.length, 3)
  assert.equal(env.sent[2].a, true)

  // Tab hidden neutralizes held controls
  env.doc.visibilityState = 'hidden'
  env.doc.emit('visibilitychange')
  assert.equal(env.sent.length, 4)
  assert.equal(env.sent[3].a, false)

  // Tab visible + gamepad disconnected emits connected: false
  env.doc.visibilityState = 'visible'
  env.setPads([])
  env.doc.emit('visibilitychange')
  assert.equal(env.sent.length, 5)
  assert.equal(env.sent[4].connected, false)

  gp.stop()
})

function makeBox({ top, left = 0, width = 100, height }) {
  return { top, left, width, height, bottom: top + height, right: left + width }
}

function makeScroller({ top, height, scrollHeight, overflowY = 'auto', parent = null }) {
  const node = {
    parentElement: parent,
    clientTop: 0,
    clientLeft: 0,
    clientHeight: height,
    clientWidth: 300,
    scrollHeight,
    scrollWidth: 300,
    scrollTop: 0,
    scrollLeft: 0,
    style: { overflowY, overflowX: 'hidden' },
    getBoundingClientRect: () => makeBox({ top, height, width: 300 }),
  }
  return node
}

function makeCard(parent, contentTop, height = 60) {
  return {
    parentElement: parent,
    ownerDocument: { body: null, documentElement: null },
    getBoundingClientRect: () => makeBox({ top: contentTop - parent.scrollTop, height }),
  }
}

const fakeWin = { getComputedStyle: (node) => node.style }

test('scrollCursorIntoView scrolls the drawer down just enough to show a card below it', () => {
  const drawer = makeScroller({ top: 400, height: 200, scrollHeight: 1200 })
  const card = makeCard(drawer, 700)
  scrollCursorIntoView(card, fakeWin, 10)
  // card bottom 760 must sit at drawer bottom 600 - margin 10 -> scroll 170
  assert.equal(drawer.scrollTop, 170)
})

test('scrollCursorIntoView scrolls up to a card above and leaves a visible card alone', () => {
  const drawer = makeScroller({ top: 400, height: 200, scrollHeight: 1200 })
  drawer.scrollTop = 300
  const above = makeCard(drawer, 450)
  scrollCursorIntoView(above, fakeWin, 10)
  assert.equal(drawer.scrollTop, 40)

  const visible = makeCard(drawer, 520)
  scrollCursorIntoView(visible, fakeWin, 10)
  assert.equal(drawer.scrollTop, 40)
})

test('scrollCursorIntoView ignores ancestors that cannot scroll', () => {
  const panel = makeScroller({ top: 400, height: 200, scrollHeight: 1200, overflowY: 'visible' })
  const card = makeCard(panel, 700)
  scrollCursorIntoView(card, fakeWin, 10)
  assert.equal(panel.scrollTop, 0)
})

test('watchGamepadCursor scrolls only when the cursor moves to another element and stops cleanly', () => {
  const drawer = makeScroller({ top: 400, height: 200, scrollHeight: 1200 })
  let current = null
  let observerCallback = null
  let disconnected = false
  const frames = []
  const win = {
    getComputedStyle: (node) => node.style,
    requestAnimationFrame: (cb) => frames.push(cb),
    MutationObserver: class {
      constructor(cb) {
        observerCallback = cb
      }
      observe() {}
      disconnect() {
        disconnected = true
      }
    },
  }
  const doc = { body: {}, querySelector: () => current }

  const watcher = watchGamepadCursor({ win, doc })
  assert.equal(drawer.scrollTop, 0)

  current = makeCard(drawer, 700)
  observerCallback()
  observerCallback()
  assert.equal(frames.length, 1, 'mutations within a frame are coalesced')
  frames.shift()()
  assert.equal(drawer.scrollTop, 172, 'default 12 px margin')

  // The user scrolls the drawer back by touch; re-renders keep the same
  // cursor element, so the watcher must not fight them.
  drawer.scrollTop = 0
  observerCallback()
  frames.shift()()
  assert.equal(drawer.scrollTop, 0)

  watcher.stop()
  assert.equal(disconnected, true)
})

test('watchGamepadCursor is a no-op without MutationObserver', () => {
  const watcher = watchGamepadCursor({ win: {}, doc: { body: {}, querySelector: () => null } })
  watcher.check()
  watcher.stop()
})
