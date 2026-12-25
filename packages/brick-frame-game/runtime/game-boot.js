/**
 * Shared boot of the Brick Frame games (brick-racer, brick-sails).
 *
 * Starts the Elm app through `initBricksRuntime` with the flags every game
 * reads, then wires the shared runtime around it: audio, storage, sharing,
 * multiplayer, the QR scanner (`setupGameRuntime`) and, when asked for, tilt
 * steering (`setupTiltSteer`). A game's `main.js` only names what is its own:
 * its storage prefix, its synth and its player name prefix.
 *
 * The Elm side of this contract is `Game.Ports` plus the game's own `Ports`
 * module (`updateAudioState`, `playSfx`).
 */

import { initBricksRuntime } from '../../brick-frame-viewport/runtime/initBricksRuntime.js'
import { postClubSessionState, readClubVisitorFromUrl } from './club-bridge.js'
import { createMultiplayerManager } from './multiplayer.js'
import { createQrCameraScanner } from './qr-camera-scanner.js'
import {
  readLanguage,
  readAudioMuted,
  readLeaderboard,
  decodeHashToByteArray,
  setupGameRuntime,
} from './game-runtime.js'
import { setupGamepad } from './gamepad.js'
import { setupTiltSteer } from './tilt-steer.js'

const DEFAULT_LDRAW_BASE = 'https://catalog.palikkaharrastajat.fi/raw'
const DEFAULT_INDICES_BASE = 'https://catalog.palikkaharrastajat.fi/indices'

/**
 * Boot a game.
 *
 * - `elm`: the compiled `Elm.Main`.
 * - `env`: the app's `import.meta.env` (`VITE_LDRAW_BASE`,
 *   `VITE_LDRAW_INDICES_BASE`, `VITE_LDRAW_FALLBACK_BASE`).
 * - `storagePrefix`: localStorage namespace, e.g. `'racer'`
 *   (`palikkakehys.<prefix>.audioMuted`, `palikkakehys.<prefix>.leaderboard`).
 * - `createAudioEngine(initialMuted)`: the game's synth, a `BaseAudioEngine`.
 * - `playerPrefix`: name prefix for players auto-joining a room link.
 * - `tiltFormat`: what the `tiltOrientationReceived` port carries, see
 *   `setupGameRuntime`.
 * - `tiltSteer`: `{ storageKey }` to turn on the calibrated tilt steering of
 *   `tilt-steer.js` (`calibrateTilt`, `tiltSteer`, `tiltStatus` ports).
 * - `node`: the element Elm takes over (default `#app`).
 * - `multiplayer`: options of `createMultiplayerManager`, e.g.
 *   `{ resilient: true }` for reconnect, resume and host migration (see
 *   `docs/multiplayer-resilience.md`).
 */
export function bootGame({
  elm,
  env = {},
  storagePrefix,
  createAudioEngine,
  playerPrefix,
  tiltFormat,
  tiltSteer,
  node = document.getElementById('app'),
  multiplayer: multiplayerOptions,
}) {
  const ldrawBase = env.VITE_LDRAW_BASE || DEFAULT_LDRAW_BASE
  const indicesBase = env.VITE_LDRAW_INDICES_BASE || DEFAULT_INDICES_BASE

  const coarsePointer =
    typeof window.matchMedia === 'function' && window.matchMedia('(pointer: coarse)').matches

  // A build link in the page URL (`#b/...` or `#model=...`) is handed to Elm
  // already inflated, so the first frame can show the player's own build.
  const initialHash = window.location.hash ?? ''
  const savedAudioMuted = readAudioMuted(storagePrefix)
  const audioEngine = createAudioEngine ? createAudioEngine(savedAudioMuted) : undefined

  const runtime = initBricksRuntime({
    elm,
    node,
    mode: 'viewer',
    ldrawBase,
    indicesBase,
    ldrawFallbackBase: env.VITE_LDRAW_FALLBACK_BASE || '/raw',
    defaultModel: '',
    loadModelInJs: false,
    extraFlags: {
      coarsePointer,
      language: readLanguage(),
      savedAudioMuted,
      savedLeaderboardJson: readLeaderboard(storagePrefix),
      baseUrl: window.location.origin + window.location.pathname,
      predecodedInitialBytes: decodeHashToByteArray(initialHash),
      reducedMotion: Boolean(window.matchMedia?.('(prefers-reduced-motion: reduce)')?.matches),
    },
    initialHash,
    syncUrlHash: true,
    useWindowResize: true,
    dragDropTarget: window,
    suppressGestureTarget: window,
  })

  const ports = runtime.app?.ports
  let clubVisitorName = readClubVisitorFromUrl().name
  const clubGame = storagePrefix === 'racer' || storagePrefix === 'sails' ? storagePrefix : ''
  const multiplayer = createMultiplayerManager(ports, undefined, {
    ...(multiplayerOptions || {}),
    getDefaultName: () => clubVisitorName,
    onRoomCodeChanged: (code) => {
      if (!clubGame) return
      postClubSessionState(
        code
          ? { game: clubGame, active: true, kind: 'room', code, hash: `#room=${code}` }
          : { game: clubGame, active: false },
      )
    },
  })
  const qrScanner = createQrCameraScanner(ports, {
    onScanned: (hash) => {
      const bytes = decodeHashToByteArray(hash)
      if (bytes) {
        ports?.binaryHashDecoded?.send(bytes)
        window.location.hash = hash
      }
    },
  })

  setupGameRuntime(ports, {
    storagePrefix,
    audioEngine,
    multiplayer,
    qrScanner,
    playerPrefix,
    onClubVisitor: (ctx) => {
      if (ctx.name) clubVisitorName = ctx.name
    },
    ...(tiltFormat ? { tiltFormat } : {}),
  })

  if (tiltSteer) {
    setupTiltSteer(ports, tiltSteer)
  }

  const gamepad = setupGamepad(ports, { audioEngine })

  return { runtime, ports, audioEngine, multiplayer, qrScanner, gamepad }
}
