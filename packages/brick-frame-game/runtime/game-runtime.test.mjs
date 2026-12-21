import assert from 'node:assert/strict'
import test from 'node:test'
import { getScreenPitchDegrees, getScreenTiltDegrees, setupGameRuntime } from './game-runtime.js'

function withMockWindow(fn) {
  const prevWindow = globalThis.window
  const listeners = new Map()
  const mockWin = {
    innerWidth: 390,
    innerHeight: 844,
    screen: { orientation: { angle: 0 } },
    location: { hash: '' },
    ondeviceorientation: null,
    addEventListener(type, handler) {
      if (!listeners.has(type)) listeners.set(type, [])
      listeners.get(type).push(handler)
    },
  }
  globalThis.window = mockWin
  try {
    return fn(listeners)
  } finally {
    if (prevWindow === undefined) {
      delete globalThis.window
    } else {
      globalThis.window = prevWindow
    }
  }
}

test('setupGameRuntime sendTilt applies 0.5 degree deadband in object mode', async () => {
  await withMockWindow(async (listeners) => {
    const sent = []
    let requestPermissionCb = null
    const ports = {
      requestTiltPermission: {
        subscribe(cb) {
          requestPermissionCb = cb
        },
      },
      tiltOrientationReceived: {
        send(val) {
          sent.push(val)
        },
      },
    }

    setupGameRuntime(ports, { tiltFormat: 'object' })
    await requestPermissionCb()

    const handlers = listeners.get('deviceorientation') ?? []
    assert.equal(handlers.length, 1)
    const sendTilt = handlers[0]

    // First event always sends
    sendTilt({ gamma: 10, beta: 55 })
    assert.equal(sent.length, 1)
    assert.deepEqual(sent[0], {
      available: true,
      gamma: getScreenTiltDegrees(55, 10),
      beta: getScreenPitchDegrees(55, 10),
    })

    // Sub-0.5 degree jitter on both axes is skipped
    sendTilt({ gamma: 10.1, beta: 55.1 })
    sendTilt({ gamma: 9.9, beta: 54.9 })
    assert.equal(sent.length, 1)

    // >= 0.5 degree change on gamma sends
    sendTilt({ gamma: 12, beta: 55 })
    assert.equal(sent.length, 2)
    assert.deepEqual(sent[1], {
      available: true,
      gamma: getScreenTiltDegrees(55, 12),
      beta: getScreenPitchDegrees(55, 12),
    })

    // >= 0.5 degree change on beta sends
    sendTilt({ gamma: 12, beta: 56 })
    assert.equal(sent.length, 3)
    assert.deepEqual(sent[2], {
      available: true,
      gamma: getScreenTiltDegrees(56, 12),
      beta: getScreenPitchDegrees(56, 12),
    })
  })
})

test('setupGameRuntime forwards parent-relayed orientation only after requestTiltPermission and from allowed origins', async () => {
  await withMockWindow(async (listeners) => {
    const sent = []
    let requestPermissionCb = null
    const ports = {
      requestTiltPermission: {
        subscribe(cb) {
          requestPermissionCb = cb
        },
      },
      tiltOrientationReceived: {
        send(val) {
          sent.push(val)
        },
      },
    }

    setupGameRuntime(ports, { tiltFormat: 'object' })
    const messageHandlers = listeners.get('message') ?? []
    assert.equal(messageHandlers.length, 1)
    const onMessage = messageHandlers[0]

    // Before requestTiltPermission (e.g. brick-racer using tilt-steer emitOrientation), do not emit
    onMessage({
      origin: 'https://kerhotila.palikkaharrastajat.fi',
      data: { type: 'brick-club:device-orientation', beta: 55, gamma: 10 },
    })
    assert.equal(sent.length, 0)

    // After requestTiltPermission (e.g. brick-sails), parent relay is active without sending available: false
    await requestPermissionCb()
    assert.equal(sent.length, 0)

    // Untrusted origin is ignored
    onMessage({
      origin: 'https://evil.example.com',
      data: { type: 'brick-club:device-orientation', beta: 70, gamma: 20 },
    })
    assert.equal(sent.length, 0)

    // Allowed origin streams orientation
    onMessage({
      origin: 'https://kerhotila.palikkaharrastajat.fi',
      data: { type: 'brick-club:device-orientation', beta: 60, gamma: 12 },
    })
    assert.equal(sent.length, 1)
    assert.deepEqual(sent[0], {
      available: true,
      gamma: getScreenTiltDegrees(60, 12),
      beta: getScreenPitchDegrees(60, 12),
    })
  })
})
