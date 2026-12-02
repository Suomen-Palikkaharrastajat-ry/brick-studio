// Unit tests of the pure parts of the shared tilt steering: the steering
// curve and how a saved choice and the phone default combine.
import assert from 'node:assert/strict'
import test from 'node:test'
import { defaultTiltOn, getScreenPitchDegrees, resolveMode, steerFromAngle } from './tilt-steer.js'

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
