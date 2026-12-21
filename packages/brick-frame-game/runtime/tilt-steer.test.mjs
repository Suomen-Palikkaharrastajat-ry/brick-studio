// Unit tests of the pure parts of the shared tilt steering: the steering
// curve and how a saved choice and the phone default combine.
import assert from 'node:assert/strict'
import test from 'node:test'
import {
  defaultTiltOn,
  getScreenPitchDegrees,
  getScreenTiltDegrees,
  resolveMode,
  setupTiltSteer,
  steerFromAngle,
} from './tilt-steer.js'

test('angles inside the dead zone steer straight ahead', () => {
  assert.equal(steerFromAngle(10, 10), 0)
  assert.equal(steerFromAngle(12.9, 10), 0)
  assert.equal(steerFromAngle(7.1, 10), 0)
})

test('full lock is reached at 22 degrees and clamped beyond', () => {
  assert.equal(steerFromAngle(22, 0), 1)
  assert.equal(steerFromAngle(-22, 0), -1)
  assert.equal(steerFromAngle(60, 0), 1)
})

test('steering grows linearly between the dead zone and full lock', () => {
  const half = 3 + (22 - 3) / 2
  assert.ok(Math.abs(steerFromAngle(half, 0) - 0.5) < 1e-9)
  assert.ok(Math.abs(steerFromAngle(-half, 0) + 0.5) < 1e-9)
})

test('angles wrap around the half turn', () => {
  assert.equal(steerFromAngle(-175, 175), steerFromAngle(10, 0))
  assert.equal(steerFromAngle(175, -175), steerFromAngle(-10, 0))
  assert.ok(steerFromAngle(-175, 175) > 0)
})

test('a saved choice wins over the phone default', () => {
  assert.equal(resolveMode('tilt', false), true)
  assert.equal(resolveMode('touch', true), false)
  assert.equal(resolveMode(null, true), true)
  assert.equal(resolveMode(null, false), false)
  assert.equal(resolveMode('something else', true), true)
})

test('tilt is on by default only on coarse pointers', () => {
  const coarse = { matchMedia: (q) => ({ matches: q === '(pointer: coarse)' }) }
  const fine = { matchMedia: () => ({ matches: false }) }
  const broken = {
    matchMedia: () => {
      throw new Error('no media queries')
    },
  }
  assert.equal(defaultTiltOn(coarse), true)
  assert.equal(defaultTiltOn(fine), false)
  assert.equal(defaultTiltOn(broken), false)
  assert.equal(defaultTiltOn({}), false)
})

function withMockWindow(win, fn) {
  const prev = globalThis.window
  globalThis.window = win
  try {
    return fn()
  } finally {
    if (prev === undefined) {
      delete globalThis.window
    } else {
      globalThis.window = prev
    }
  }
}

test('getScreenPitchDegrees matches beta in portrait and gamma in landscape', () => {
  // Portrait (angle 0): forward tilt lowers beta (e.g. 55 -> 35), backward raises beta (55 -> 75)
  withMockWindow({ innerWidth: 390, innerHeight: 844, screen: { orientation: { angle: 0 } } }, () => {
    assert.ok(Math.abs(getScreenPitchDegrees(55, 0) - 55) < 1e-6)
    assert.ok(Math.abs(getScreenPitchDegrees(35, 0) - 35) < 1e-6)
    assert.ok(Math.abs(getScreenPitchDegrees(75, 0) - 75) < 1e-6)
  })

  // Landscape-primary (angle 90): +x is top edge, so gamma = -55 is 55 deg pitch facing user
  withMockWindow({ innerWidth: 844, innerHeight: 390, screen: { orientation: { angle: 90 } } }, () => {
    const neutral = getScreenPitchDegrees(0, -55)
    const forward = getScreenPitchDegrees(0, -35)
    const backward = getScreenPitchDegrees(0, -75)
    assert.ok(Math.abs(neutral - 55) < 1e-6)
    assert.ok(Math.abs(forward - 35) < 1e-6)
    assert.ok(Math.abs(backward - 75) < 1e-6)
    // Steering roll (beta = 20) does not corrupt pitch
    assert.ok(Math.abs(getScreenPitchDegrees(20, -35) - 35) < 1e-6)
  })

  // Landscape-secondary (angle 270): -x is top edge, so gamma = +55 is 55 deg pitch facing user
  withMockWindow({ innerWidth: 844, innerHeight: 390, screen: { orientation: { angle: 270 } } }, () => {
    assert.ok(Math.abs(getScreenPitchDegrees(0, 55) - 55) < 1e-6)
    assert.ok(Math.abs(getScreenPitchDegrees(0, 35) - 35) < 1e-6)
    assert.ok(Math.abs(getScreenPitchDegrees(0, 75) - 75) < 1e-6)
  })
})

function withMockTiltEnv({ coarse = true, saved = null, angle = 0 } = {}, fn) {
  const prevWindow = globalThis.window
  const prevDocument = globalThis.document
  const prevNavigator = globalThis.navigator
  const winListeners = new Map()
  const screenListeners = new Map()
  const docListeners = new Map()
  const store = new Map()
  if (saved !== null) store.set('racer.steerMode', saved)

  const addTo = (map) => (type, handler) => {
    if (!map.has(type)) map.set(type, [])
    map.get(type).push(handler)
  }

  const isLandscape = angle === 90 || angle === 270
  const screenOrientation = {
    angle,
    addEventListener: addTo(screenListeners),
  }
  const mockWin = {
    innerWidth: isLandscape ? 844 : 390,
    innerHeight: isLandscape ? 390 : 844,
    DeviceOrientationEvent: function DeviceOrientationEvent() {},
    localStorage: {
      getItem: (k) => (store.has(k) ? store.get(k) : null),
      setItem: (k, v) => store.set(k, v),
    },
    matchMedia: (q) => ({
      matches:
        (q === '(pointer: coarse)' && coarse) ||
        (q === '(orientation: landscape)' && isLandscape),
    }),
    screen: { orientation: screenOrientation },
    addEventListener: addTo(winListeners),
  }
  const mockDoc = {
    addEventListener: addTo(docListeners),
  }

  globalThis.window = mockWin
  globalThis.document = mockDoc
  Object.defineProperty(globalThis, 'navigator', {
    value: { maxTouchPoints: coarse ? 5 : 0 },
    configurable: true,
  })

  try {
    return fn({
      win: mockWin,
      emitWin: (type, event = {}) => {
        for (const h of winListeners.get(type) ?? []) h(event)
      },
      emitScreenChange: () => {
        for (const h of screenListeners.get('change') ?? []) h()
      },
    })
  } finally {
    if (prevWindow === undefined) delete globalThis.window
    else globalThis.window = prevWindow
    if (prevDocument === undefined) delete globalThis.document
    else globalThis.document = prevDocument
    if (prevNavigator === undefined) delete globalThis.navigator
    else {
      Object.defineProperty(globalThis, 'navigator', {
        value: prevNavigator,
        configurable: true,
      })
    }
  }
}

function makeMockPorts() {
  const orientationSent = []
  const steerSent = []
  const statusSent = []
  let calibrateCb = null
  const ports = {
    tiltOrientationReceived: { send: (v) => orientationSent.push(v) },
    tiltSteer: { send: (v) => steerSent.push(v) },
    tiltStatus: { send: (v) => statusSent.push(v) },
    calibrateTilt: {
      subscribe: (cb) => {
        calibrateCb = cb
      },
    },
  }
  return { ports, orientationSent, steerSent, statusSent, calibrate: () => calibrateCb?.() }
}

test('setupTiltSteer does not emit orientation when emitOrientation is false or omitted', () => {
  withMockTiltEnv({ coarse: true }, ({ emitWin }) => {
    const { ports, orientationSent, steerSent } = makeMockPorts()
    setupTiltSteer(ports, { storageKey: 'racer.steerMode', forceOnPhones: true })
    emitWin('deviceorientation', { beta: 55, gamma: 10 })
    emitWin('deviceorientation', { beta: 75, gamma: 20 })
    assert.ok(steerSent.length >= 1)
    assert.deepEqual(orientationSent, [])
  })
})

test('setupTiltSteer does not emit orientation when tilt is disabled', () => {
  withMockTiltEnv({ coarse: true, saved: 'touch' }, ({ emitWin }) => {
    const { ports, orientationSent } = makeMockPorts()
    setupTiltSteer(ports, { storageKey: 'racer.steerMode', emitOrientation: true })
    emitWin('deviceorientation', { beta: 55, gamma: 10 })
    assert.deepEqual(orientationSent, [])
  })
})

test('setupTiltSteer emits screen-relative orientation with 0.5° deadband and resets on calibrateTilt and orientationchange', () => {
  withMockTiltEnv({ coarse: true, angle: 0 }, ({ emitWin, emitScreenChange }) => {
    const { ports, orientationSent, calibrate } = makeMockPorts()
    setupTiltSteer(ports, {
      storageKey: 'racer.steerMode',
      forceOnPhones: true,
      emitOrientation: true,
    })

    // First sample always sends
    emitWin('deviceorientation', { beta: 55, gamma: 10 })
    assert.equal(orientationSent.length, 1)
    assert.deepEqual(orientationSent[0], {
      available: true,
      gamma: getScreenTiltDegrees(55, 10),
      beta: getScreenPitchDegrees(55, 10),
    })

    // Sub-0.5° jitter on both axes is suppressed
    emitWin('deviceorientation', { beta: 55.2, gamma: 10.2 })
    emitWin('deviceorientation', { beta: 54.8, gamma: 9.8 })
    assert.equal(orientationSent.length, 1)

    // >= 0.5° pitch change sends
    emitWin('deviceorientation', { beta: 56, gamma: 10 })
    assert.equal(orientationSent.length, 2)
    assert.deepEqual(orientationSent[1], {
      available: true,
      gamma: getScreenTiltDegrees(56, 10),
      beta: getScreenPitchDegrees(56, 10),
    })

    // >= 0.5° roll change sends
    emitWin('deviceorientation', { beta: 56, gamma: 12 })
    assert.equal(orientationSent.length, 3)

    // Identical sample is suppressed until calibrateTilt resets deadband
    emitWin('deviceorientation', { beta: 56, gamma: 12 })
    assert.equal(orientationSent.length, 3)
    calibrate()
    emitWin('deviceorientation', { beta: 56, gamma: 12 })
    assert.equal(orientationSent.length, 4)

    // orientationchange resets deadband
    emitWin('deviceorientation', { beta: 56, gamma: 12 })
    assert.equal(orientationSent.length, 4)
    emitWin('orientationchange')
    emitWin('deviceorientation', { beta: 56, gamma: 12 })
    assert.equal(orientationSent.length, 5)

    // screen.orientation change resets deadband
    emitWin('deviceorientation', { beta: 56, gamma: 12 })
    assert.equal(orientationSent.length, 5)
    emitScreenChange()
    emitWin('deviceorientation', { beta: 56, gamma: 12 })
    assert.equal(orientationSent.length, 6)
  })
})

test('emitted pitch matches Racer.TiltPitch sign convention (backward tilt increases beta -> negative neutral - beta)', () => {
  // Portrait: tipping top of phone towards user raises beta (55 -> 75)
  withMockTiltEnv({ coarse: true, angle: 0 }, ({ emitWin }) => {
    const { ports, orientationSent } = makeMockPorts()
    setupTiltSteer(ports, {
      storageKey: 'racer.steerMode',
      forceOnPhones: true,
      emitOrientation: true,
    })

    emitWin('deviceorientation', { beta: 55, gamma: 0 })
    emitWin('deviceorientation', { beta: 75, gamma: 0 })
    const neutral = orientationSent[0].beta
    const tiltedBack = orientationSent[1].beta
    assert.ok(tiltedBack > neutral, `expected backward tilt beta ${tiltedBack} > neutral ${neutral}`)
    assert.ok(neutral - tiltedBack < -14, 'expected neutral - beta < -14 for Racer.TiltPitch.Backward')
  })

  // Landscape-primary (angle 90): tipping top of phone towards user moves gamma from -55 to -75
  withMockTiltEnv({ coarse: true, angle: 90 }, ({ emitWin }) => {
    const { ports, orientationSent } = makeMockPorts()
    setupTiltSteer(ports, {
      storageKey: 'racer.steerMode',
      forceOnPhones: true,
      emitOrientation: true,
    })

    emitWin('deviceorientation', { beta: 0, gamma: -55 })
    emitWin('deviceorientation', { beta: 0, gamma: -75 })
    const neutral = orientationSent[0].beta
    const tiltedBack = orientationSent[1].beta
    assert.ok(tiltedBack > neutral, `expected backward tilt beta ${tiltedBack} > neutral ${neutral}`)
    assert.ok(neutral - tiltedBack < -14, 'expected neutral - beta < -14 for Racer.TiltPitch.Backward')
  })
})

test('setupTiltSteer accepts parent-relayed orientation from allowed club origin and ignores untrusted origins', () => {
  withMockTiltEnv({ coarse: true, angle: 0 }, ({ emitWin }) => {
    const { ports, orientationSent, steerSent } = makeMockPorts()
    setupTiltSteer(ports, {
      storageKey: 'racer.steerMode',
      forceOnPhones: true,
      emitOrientation: true,
    })

    // Untrusted origin is ignored
    emitWin('message', {
      origin: 'https://evil.example.com',
      data: { type: 'brick-club:device-orientation', beta: 55, gamma: 20 },
    })
    assert.equal(steerSent.length, 0)
    assert.equal(orientationSent.length, 0)

    // Allowed club origin sets neutral on first sample, then steers & emits pitch
    emitWin('message', {
      origin: 'https://kerhotila.palikkaharrastajat.fi',
      data: { type: 'brick-club:device-orientation', beta: 55, gamma: 0 },
    })
    emitWin('message', {
      origin: 'https://kerhotila.palikkaharrastajat.fi',
      data: { type: 'brick-club:device-orientation', beta: 75, gamma: 22 },
    })

    assert.ok(steerSent.length >= 2)
    assert.ok(steerSent[steerSent.length - 1] > 0)
    assert.equal(
      steerSent[steerSent.length - 1],
      steerFromAngle(getScreenTiltDegrees(75, 22), getScreenTiltDegrees(55, 0)),
    )
    assert.equal(orientationSent.length, 2)
    assert.ok(orientationSent[1].beta > orientationSent[0].beta)
  })
})

test('setupTiltSteer recovers via parent relay when cross-origin iframe requestPermission rejects on iOS', async () => {
  const prevElement = globalThis.Element
  class MockElement {
    closest() {
      return null
    }
  }
  globalThis.Element = MockElement

  try {
    await withMockTiltEnv({ coarse: true, angle: 0 }, async ({ win, emitWin }) => {
      win.parent = {}
      win.DeviceOrientationEvent.requestPermission = () => Promise.reject(new Error('cross-origin iframe blocked'))
      const docClickHandlers = []
      globalThis.document.addEventListener = (type, handler) => {
        if (type === 'click') docClickHandlers.push(handler)
      }

      const { ports, steerSent, statusSent } = makeMockPorts()
      setupTiltSteer(ports, {
        storageKey: 'racer.steerMode',
        forceOnPhones: true,
        emitOrientation: true,
      })

      // Simulate a tap inside the iframe before any relayed orientation arrives
      for (const h of docClickHandlers) {
        h({ target: new MockElement() })
      }
      await new Promise((r) => setTimeout(r, 10))
      assert.equal(statusSent[statusSent.length - 1].enabled, false)

      // Parent club window relays orientation after top-level iOS grant -> tilt resumes automatically
      emitWin('message', {
        origin: 'https://kerhotila.palikkaharrastajat.fi',
        data: { type: 'brick-club:device-orientation', beta: 55, gamma: 0 },
      })
      emitWin('message', {
        origin: 'https://kerhotila.palikkaharrastajat.fi',
        data: { type: 'brick-club:device-orientation', beta: 55, gamma: 22 },
      })

      assert.equal(statusSent[statusSent.length - 1].enabled, true)
      assert.ok(steerSent[steerSent.length - 1] > 0.5)
      assert.equal(
        steerSent[steerSent.length - 1],
        steerFromAngle(getScreenTiltDegrees(55, 22), getScreenTiltDegrees(55, 0)),
      )
    })
  } finally {
    if (prevElement === undefined) delete globalThis.Element
    else globalThis.Element = prevElement
  }
})

test('setupTiltSteer prefers native deviceorientation once native events arrive', () => {
  withMockTiltEnv({ coarse: true, angle: 0 }, ({ emitWin }) => {
    const { ports, steerSent } = makeMockPorts()
    setupTiltSteer(ports, {
      storageKey: 'racer.steerMode',
      forceOnPhones: true,
    })

    emitWin('deviceorientation', { beta: 55, gamma: 0 })
    const countAfterNative = steerSent.length

    // Relayed event after native should be ignored (no duplicate / conflicting steering)
    emitWin('message', {
      origin: 'https://kerhotila.palikkaharrastajat.fi',
      data: { type: 'brick-club:device-orientation', beta: 55, gamma: 22 },
    })
    assert.equal(steerSent.length, countAfterNative)
  })
})
