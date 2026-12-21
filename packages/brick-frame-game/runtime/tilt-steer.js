// Tilt steering shared by the Brick Frame games.
//
// Reads DeviceOrientationEvent, turns the phone's roll (relative to the
// screen, so it works in portrait and landscape) into a steering value
// -1 .. 1 and sends it to Elm through the `tiltSteer` port. Elm stays pure:
// it only receives numbers and a status record.
//
// - Neutral point: the angle at race start (`calibrateTilt` port) is
//   "straight ahead". Rotating the screen re-calibrates.
// - Dead zone of a few degrees, full helm at about 22 degrees.
// - On by default on phones (`(pointer: coarse)`), off elsewhere.
// - `forceOnPhones`: phones always steer by tilt; no toggle is needed.
// - On/off toggle: any element with `data-tilt-toggle`. The choice is saved
//   in localStorage under the game's `storageKey` and overrides the default.
//   On iOS the permission prompt must run inside a tap, so the toggle is
//   handled here, in the click itself, not through an Elm command. While
//   tilt is wanted but not yet listening, the next tap anywhere (the race
//   start button included) asks for the permission.
// - If permission is denied or no sensor exists, tilt quietly switches off
//   and the on-screen buttons keep working.
//
// - `emitOrientation`: when true, also send `{ available: true, gamma, beta }`
//   (screen-relative roll and pitch in degrees, with a 0.5° deadband matching
//   `game-runtime.js`) through `tiltOrientationReceived` while tilt is on.
//   Defaults to false so games that already stream orientation via
//   `requestTiltPermission` / `game-runtime.js` do not receive duplicates.
//
// The Elm side of this contract is `Game.Ports.calibrateTilt`,
// `Game.Ports.tiltSteer`, `Game.Ports.tiltStatus`, and (when
// `emitOrientation` is true) `Game.Ports.tiltOrientationReceived`.

import { extractRelayedOrientation } from './club-bridge.js'

const DEAD_ZONE_DEG = 3
const FULL_LOCK_DEG = 22
const ORIENTATION_DEADBAND_DEG = 0.5

// Phones (touch-primary screens) start with tilt on; other devices start with
// buttons. A choice saved with the toggle always wins over this default.
export function defaultTiltOn(win = typeof window !== 'undefined' ? window : undefined) {
  try {
    return typeof win?.matchMedia === 'function' && win.matchMedia('(pointer: coarse)').matches
  } catch {
    return false
  }
}

export function resolveMode(saved, phoneDefault) {
  if (saved === 'tilt') return true
  if (saved === 'touch') return false
  return phoneDefault
}

function readMode(storageKey) {
  let saved = null
  try {
    saved = window.localStorage.getItem(storageKey)
  } catch {}
  return resolveMode(saved, defaultTiltOn())
}

function saveMode(storageKey, tilt) {
  try {
    window.localStorage.setItem(storageKey, tilt ? 'tilt' : 'touch')
  } catch {}
}

export function steerFromAngle(angleDeg, neutralDeg) {
  let d = angleDeg - neutralDeg
  if (d > 180) d -= 360
  if (d < -180) d += 360
  const mag = Math.abs(d)
  if (mag <= DEAD_ZONE_DEG) return 0
  const v = Math.min(1, (mag - DEAD_ZONE_DEG) / (FULL_LOCK_DEG - DEAD_ZONE_DEG))
  return Math.sign(d) * v
}

/**
 * Wire tilt steering to the game's ports.
 *
 * `storageKey` is the localStorage key that remembers the player's choice
 * (`'tilt'` or `'touch'`), e.g. `'sails.steerMode'`.
 * `emitOrientation` enables forwarding `{ available: true, gamma, beta }`
 * screen-relative angles to `ports.tiltOrientationReceived` with a 0.5°
 * deadband while tilt is enabled.
 */
export function setupTiltSteer(
  ports,
  { storageKey, forceOnPhones = false, emitOrientation = false } = {},
) {
  const hasApi = typeof window !== 'undefined' && 'DeviceOrientationEvent' in window
  const hasTouch =
    (typeof navigator !== 'undefined' && navigator.maxTouchPoints > 0) ||
    (typeof window.matchMedia === 'function' && window.matchMedia('(pointer: coarse)').matches)
  const available = hasApi && hasTouch
  const needsPermission =
    hasApi && typeof window.DeviceOrientationEvent.requestPermission === 'function'

  // `forceOnPhones`: on phones tilt is always on (the saved choice is ignored)
  // and there is no toggle. Only when permission is denied or no sensor
  // reports does tilt switch off, and then the on-screen buttons take over.
  const forced = forceOnPhones && defaultTiltOn()
  const wantedByDefault = forced || readMode(storageKey)
  const isEmbedded = typeof window !== 'undefined' && window.parent && window.parent !== window
  let enabled = available && wantedByDefault
  let permitted = !needsPermission
  let requesting = false
  let listening = false
  let userTurnedOff = false
  let receivedNativeOrientation = false
  let usingParentRelay = false
  let lastAngle = null
  let neutral = null
  let lastSent = null
  let lastSentGamma = null
  let lastSentBeta = null

  function sendStatus() {
    ports?.tiltStatus?.send({ available, enabled })
  }

  function resetOrientationDeadband() {
    lastSentGamma = null
    lastSentBeta = null
  }

  function sendOrientation(gamma, beta) {
    if (
      lastSentGamma !== null &&
      lastSentBeta !== null &&
      Math.abs(gamma - lastSentGamma) < ORIENTATION_DEADBAND_DEG &&
      Math.abs(beta - lastSentBeta) < ORIENTATION_DEADBAND_DEG
    ) {
      return
    }
    lastSentGamma = gamma
    lastSentBeta = beta
    ports?.tiltOrientationReceived?.send({ available: true, gamma, beta })
  }

  function send(v) {
    // Skip repeats so Elm is not woken 60 times a second for nothing.
    if (lastSent !== null && Math.abs(v - lastSent) < 0.01) return
    lastSent = v
    ports?.tiltSteer?.send(v)
  }

  function onOrientation(event) {
    if (typeof event.gamma !== 'number' && typeof event.beta !== 'number') return
    const rawBeta = event.beta ?? 0
    const rawGamma = event.gamma ?? 0
    const angle = getScreenTiltDegrees(rawBeta, rawGamma)
    lastAngle = angle
    if (neutral === null) neutral = angle
    if (enabled) {
      send(steerFromAngle(angle, neutral))
      if (emitOrientation) {
        sendOrientation(angle, getScreenPitchDegrees(rawBeta, rawGamma))
      }
    }
  }

  function onNativeOrientation(event) {
    if (typeof event.gamma !== 'number' && typeof event.beta !== 'number') return
    receivedNativeOrientation = true
    onOrientation(event)
  }

  function onParentMessage(event) {
    if (!available || receivedNativeOrientation) return
    const sample = extractRelayedOrientation(event)
    if (!sample) return
    usingParentRelay = true
    permitted = true
    listening = true
    if (!enabled && !userTurnedOff && wantedByDefault) {
      enabled = true
      neutral = null
      resetOrientationDeadband()
      sendStatus()
    }
    onOrientation(sample)
  }

  function listen() {
    if (listening) return
    listening = true
    window.addEventListener('deviceorientation', onNativeOrientation, true)
  }

  function turnOff(persist = true) {
    enabled = false
    if (persist) saveMode(storageKey, false)
    resetOrientationDeadband()
    send(0)
    sendStatus()
  }

  // Must be called synchronously from a tap.
  function enable() {
    if (!available) return
    userTurnedOff = false
    if (usingParentRelay || permitted) {
      enabled = true
      saveMode(storageKey, true)
      neutral = null
      resetOrientationDeadband()
      if (!usingParentRelay) listen()
      sendStatus()
      return
    }
    if (requesting) return
    requesting = true
    let request
    try {
      request = window.DeviceOrientationEvent.requestPermission()
    } catch {
      requesting = false
      if (!usingParentRelay) turnOff(!isEmbedded)
      return
    }
    Promise.resolve(request)
      .then((result) => {
        requesting = false
        if (result === 'granted') {
          permitted = true
          enabled = true
          saveMode(storageKey, true)
          neutral = null
          resetOrientationDeadband()
          listen()
          sendStatus()
        } else if (!usingParentRelay) {
          turnOff(!isEmbedded)
        }
      })
      .catch(() => {
        requesting = false
        if (!usingParentRelay) turnOff(!isEmbedded)
      })
  }

  document.addEventListener(
    'click',
    (event) => {
      const target = event.target instanceof Element ? event.target : null
      if (!target) return
      if (target.closest('[data-tilt-toggle]')) {
        if (enabled) {
          userTurnedOff = true
          turnOff(true)
        } else {
          enable()
        }
      } else if (enabled && !listening) {
        // Tilt is wanted but the sensor is not listening yet (iOS: the
        // permission has not been granted). Any tap, the race start button
        // included, asks for it, so the player never has to toggle tilt off
        // and on again. `enable` runs synchronously inside this tap.
        enable()
      }
    },
    true,
  )

  if (typeof window !== 'undefined') {
    window.addEventListener('message', onParentMessage)
  }

  ports?.calibrateTilt?.subscribe(() => {
    neutral = lastAngle
    lastSent = null
    resetOrientationDeadband()
    if (enabled) send(0)
  })

  const recalibrate = () => {
    neutral = null
    resetOrientationDeadband()
  }
  window.addEventListener('orientationchange', recalibrate)
  window.screen?.orientation?.addEventListener?.('change', recalibrate)

  // Without an iOS-style prompt, tilt (saved or default) can start listening
  // now. With one, the first tap on the start button asks for permission.
  if (enabled && permitted) listen()
  sendStatus()
  setTimeout(sendStatus, 0)
}

function deviceUpVector(betaDeg, gammaDeg) {
  const degToRad = Math.PI / 180
  const b = betaDeg * degToRad
  const g = gammaDeg * degToRad

  // Earth "Up" unit vector in physical device coordinates (W3C Z-X'-Y'' rotation matrix row 3):
  // +x = portrait right edge, +y = portrait top edge, +z = out of front screen
  return {
    ux: -Math.cos(b) * Math.sin(g),
    uy: Math.sin(b),
    uz: Math.cos(b) * Math.cos(g),
  }
}

function screenOrientationAxes(ux, uy) {
  const hasWin = typeof window !== 'undefined'
  const legacyAngle = hasWin && typeof window.orientation === 'number' ? window.orientation : null
  const modernAngle =
    hasWin &&
    typeof window.screen !== 'undefined' &&
    window.screen.orientation &&
    typeof window.screen.orientation.angle === 'number'
      ? window.screen.orientation.angle
      : null
  const mediaLandscape =
    hasWin && typeof window.matchMedia === 'function' && window.matchMedia('(orientation: landscape)').matches
  const innerLandscape = hasWin && window.innerWidth > window.innerHeight

  const isLandscape =
    mediaLandscape ||
    innerLandscape ||
    legacyAngle === 90 ||
    legacyAngle === -90 ||
    modernAngle === 90 ||
    modernAngle === 270

  let negURight
  let uTopSigned
  if (isLandscape) {
    let topIsPosX
    if (Math.abs(ux) > 0.14) {
      topIsPosX = ux > 0
    } else if (legacyAngle === 90 || legacyAngle === -90) {
      topIsPosX = legacyAngle === 90
    } else {
      topIsPosX = modernAngle !== 270
    }

    if (topIsPosX) {
      negURight = uy
      uTopSigned = ux
    } else {
      negURight = -uy
      uTopSigned = -ux
    }
  } else if (legacyAngle === 180 || modernAngle === 180) {
    negURight = ux
    uTopSigned = -uy
  } else {
    negURight = -ux
    uTopSigned = uy
  }

  return { negURight, uTopSigned }
}

export function getScreenTiltDegrees(betaDeg, gammaDeg) {
  const { ux, uy, uz } = deviceUpVector(betaDeg, gammaDeg)
  const { negURight, uTopSigned } = screenOrientationAxes(ux, uy)
  const denom = Math.max(0.35, Math.hypot(Math.abs(uTopSigned), uz * 0.5))
  return Math.atan2(negURight, denom) * (180 / Math.PI)
}

export function getScreenPitchDegrees(betaDeg, gammaDeg) {
  const { ux, uy, uz } = deviceUpVector(betaDeg, gammaDeg)
  const { uTopSigned } = screenOrientationAxes(ux, uy)
  return Math.atan2(uTopSigned, uz) * (180 / Math.PI)
}
