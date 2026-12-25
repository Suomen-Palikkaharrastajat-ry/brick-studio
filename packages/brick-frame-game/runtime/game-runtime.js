import { decodeHash, isBinaryHash } from '../../brick-frame-viewport/runtime/url-hash-codec.js'
import {
  extractClubVisitorContext,
  extractRelayedOrientation,
  readClubVisitorFromUrl,
  setupClubBridge,
} from './club-bridge.js'
import { setupFullscreen } from './fullscreen.js'
import { getScreenPitchDegrees, getScreenTiltDegrees } from './tilt-steer.js'

export { getScreenPitchDegrees, getScreenTiltDegrees }

export { DEFAULT_LANGUAGE, LANG_KEY, readLanguage } from './language.js'

export function readAudioMuted(storagePrefix) {
  try {
    return window.localStorage.getItem(`palikkakehys.${storagePrefix}.audioMuted`) === '1'
  } catch {
    return false
  }
}

export function readLeaderboard(storagePrefix) {
  try {
    return window.localStorage.getItem(`palikkakehys.${storagePrefix}.leaderboard`) || '[]'
  } catch {
    return '[]'
  }
}

export function extractBinaryHashFragment(rawInput) {
  const str = String(rawInput ?? '').trim()
  const hashIdx = str.indexOf('#')
  const candidate = hashIdx >= 0 ? str.slice(hashIdx) : str

  const parts = candidate.replace(/^#/, '').split('&')
  for (const part of parts) {
    if (part.startsWith('b/')) {
      return `#${part}`
    }
  }
  if (isBinaryHash(candidate)) {
    return candidate.startsWith('#') ? candidate : `#${candidate}`
  }
  return null
}

export function decodeHashToByteArray(rawHash) {
  const binaryFrag = extractBinaryHashFragment(rawHash)
  if (!binaryFrag) return null
  try {
    const bytes = decodeHash(binaryFrag)
    return bytes ? Array.from(bytes) : null
  } catch {
    return null
  }
}

/**
 * Standard game port wiring, audio unlocking, multiplayer room auto-join,
 * QR scanner wiring, and tilt orientation lifecycle.
 */
export function setupGameRuntime(ports, options = {}) {
  const {
    storagePrefix = 'game',
    audioEngine,
    multiplayer,
    qrScanner,
    playerPrefix = 'Player ',
    tiltFormat = 'object', // 'object' for { available, gamma, beta }, 'normalized' for Float (-1..1)
    onModelDecoded,
    onClubVisitor,
  } = options

  const audioKey = `palikkakehys.${storagePrefix}.audioMuted`
  const boardKey = `palikkakehys.${storagePrefix}.leaderboard`
  let clubVisitorName = readClubVisitorFromUrl().name

  // 1. Audio unlock listeners
  if (audioEngine) {
    const unlockAudioOnce = () => {
      audioEngine.unlock()
    }
    window.addEventListener('pointerdown', unlockAudioOnce, { passive: true })
    window.addEventListener('keydown', unlockAudioOnce, { passive: true })
    window.addEventListener('touchstart', unlockAudioOnce, { passive: true })

    ports?.updateAudioState?.subscribe((state) => {
      try {
        audioEngine.updateContinuous(state)
      } catch (err) {
        console.warn('[game-runtime] updateAudioState failed', err)
      }
    })

    ports?.playSfx?.subscribe((event) => {
      try {
        audioEngine.playSfx(event)
      } catch (err) {
        console.warn('[game-runtime] playSfx failed', err)
      }
    })

    ports?.setAudioMuted?.subscribe((nextMuted) => {
      try {
        audioEngine.setMuted(nextMuted)
      } catch (err) {
        console.warn('[game-runtime] setAudioMuted failed', err)
      }
      try {
        window.localStorage.setItem(audioKey, nextMuted ? '1' : '0')
      } catch {}
    })
  }

  // 1b. Fullscreen toggle & change events
  setupFullscreen(ports)

  // 1c. Brick Club parent iframe postMessage bridge
  setupClubBridge(ports)
  const initialClubVisitor = readClubVisitorFromUrl()
  if ((initialClubVisitor.name || initialClubVisitor.lang) && typeof onClubVisitor === 'function') {
    onClubVisitor({ name: initialClubVisitor.name, lang: initialClubVisitor.lang, isMember: false })
  }

  // 2. Storage & Language
  ports?.storeLanguage?.subscribe((lang) => {
    try {
      window.localStorage.setItem(LANG_KEY, lang)
    } catch {}
  })

  ports?.saveLeaderboard?.subscribe((jsonStr) => {
    try {
      window.localStorage.setItem(boardKey, String(jsonStr ?? '[]'))
    } catch {}
  })

  // 3. Binary hash decoding & sharing
  ports?.decodeBinaryHash?.subscribe((rawInput) => {
    const bytes = decodeHashToByteArray(rawInput)
    ports?.binaryHashDecoded?.send(bytes)
    if (bytes && typeof onModelDecoded === 'function') {
      onModelDecoded(rawInput, bytes)
    }
  })

  ports?.copyShareUrl?.subscribe((hashOrUrl) => {
    const full = String(hashOrUrl ?? '').startsWith('#')
      ? new URL(hashOrUrl, window.location.href).href
      : String(hashOrUrl ?? '')
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(full).catch(() => {})
    }
  })

  // 4. Device orientation & tilt steering
  let tiltAttached = false
  let tiltRequested = false
  let receivedNativeOrientation = false
  let usingParentRelay = false
  let lastSentGamma = null
  let lastSentBeta = null
  function resetTiltDeadband() {
    lastSentGamma = null
    lastSentBeta = null
  }
  function sendTilt(event) {
    const hasAngles = typeof event.gamma === 'number' || typeof event.beta === 'number'
    const rawGamma = typeof event.gamma === 'number' ? event.gamma : 0
    const rawBeta = typeof event.beta === 'number' ? event.beta : 0
    const steerGamma = hasAngles ? getScreenTiltDegrees(rawBeta, rawGamma) : 0
    const pitchBeta = hasAngles ? getScreenPitchDegrees(rawBeta, rawGamma) : 0

    if (tiltFormat === 'normalized') {
      const clamped = Math.max(-45, Math.min(45, steerGamma))
      ports?.tiltOrientationReceived?.send(clamped / 45.0)
    } else {
      if (
        lastSentGamma !== null &&
        lastSentBeta !== null &&
        Math.abs(steerGamma - lastSentGamma) < 0.5 &&
        Math.abs(pitchBeta - lastSentBeta) < 0.5
      ) {
        return
      }
      lastSentGamma = steerGamma
      lastSentBeta = pitchBeta
      ports?.tiltOrientationReceived?.send({
        available: hasAngles,
        gamma: steerGamma,
        beta: pitchBeta,
      })
    }
  }

  function onNativeTilt(event) {
    if (typeof event.gamma === 'number' || typeof event.beta === 'number') {
      receivedNativeOrientation = true
    }
    sendTilt(event)
  }

  function attachTiltListener() {
    if (tiltAttached) return
    tiltAttached = true
    resetTiltDeadband()
    window.addEventListener('deviceorientation', onNativeTilt, true)
  }

  if (typeof window !== 'undefined') {
    window.addEventListener('message', (event) => {
      const visitorCtx = extractClubVisitorContext(event)
      if (visitorCtx) {
        if (visitorCtx.name) clubVisitorName = visitorCtx.name
        if (typeof onClubVisitor === 'function') onClubVisitor(visitorCtx)
        return
      }
      if (receivedNativeOrientation) return
      const sample = extractRelayedOrientation(event)
      if (!sample) return
      usingParentRelay = true
      if (tiltRequested) {
        sendTilt(sample)
      }
    })
  }

  ports?.requestTiltPermission?.subscribe(async () => {
    tiltRequested = true
    if (usingParentRelay) {
      resetTiltDeadband()
      return
    }
    try {
      if (
        typeof DeviceOrientationEvent !== 'undefined' &&
        typeof DeviceOrientationEvent.requestPermission === 'function'
      ) {
        const result = await DeviceOrientationEvent.requestPermission()
        if (result === 'granted') {
          attachTiltListener()
        } else if (!usingParentRelay) {
          resetTiltDeadband()
          if (tiltFormat === 'normalized') {
            ports?.tiltOrientationReceived?.send(0)
          } else {
            ports?.tiltOrientationReceived?.send({ available: false, gamma: 0, beta: 0 })
          }
        }
      } else if (typeof window !== 'undefined' && 'ondeviceorientation' in window) {
        attachTiltListener()
      } else if (!usingParentRelay) {
        resetTiltDeadband()
        if (tiltFormat === 'normalized') {
          ports?.tiltOrientationReceived?.send(0)
        } else {
          ports?.tiltOrientationReceived?.send({ available: false, gamma: 0, beta: 0 })
        }
      }
    } catch {
      if (!usingParentRelay) {
        resetTiltDeadband()
        if (tiltFormat === 'normalized') {
          ports?.tiltOrientationReceived?.send(0)
        } else {
          ports?.tiltOrientationReceived?.send({ available: false, gamma: 0, beta: 0 })
        }
      }
    }
  })

  // 5. Hash change listener
  window.addEventListener('hashchange', () => {
    ports?.hashChanged?.send(window.location.hash ?? '')
  })

  // 6. Multiplayer room auto-join from URL hash (#room=CODE or #join=CODE)
  if (multiplayer) {
    try {
      const hashStr = window.location.hash || ''
      const roomMatch = hashStr.match(/[#&](?:room|join)=([A-Za-z0-9]{4,12})/i)
      if (roomMatch && roomMatch[1]) {
        setTimeout(() => {
          const code = roomMatch[1].toUpperCase()
          const fallbackName = clubVisitorName || playerPrefix + Math.floor(Math.random() * 900 + 100)
          if (multiplayer.resilient && multiplayer.resumeOrJoin) {
            // A reload of a room page: resume it (as its host, if this tab
            // hosted it), under the name this tab played with.
            multiplayer.resumeOrJoin(code, clubVisitorName || multiplayer.savedName?.() || fallbackName, '')
          } else {
            multiplayer.joinRoom(code, fallbackName, '')
          }
        }, 100)
      }
    } catch {}
  }
}
