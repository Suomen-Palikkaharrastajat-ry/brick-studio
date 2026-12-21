// Shared postMessage bridge for handing finished builds from an embedded
// game workbench iframe back to a Brick Club parent host.

const ALLOWED_GAMES = new Set(['racer', 'sails', 'city', 'play'])
const DEFAULT_CLUB_ORIGIN = 'https://kerhotila.palikkaharrastajat.fi'
const MAX_TITLE_LENGTH = 60

export const CLUB_DEVICE_ORIENTATION_TYPE = 'brick-club:device-orientation'

/**
 * Return whether an origin is permitted to host a Brick Club iframe bridge.
 */
export function isAllowedClubOrigin(origin) {
  if (typeof origin !== 'string' || !origin) return false
  try {
    const parsed = new URL(origin)
    if (parsed.protocol === 'https:') {
      return (
        parsed.hostname === 'palikkaharrastajat.fi' ||
        parsed.hostname.endsWith('.palikkaharrastajat.fi')
      )
    }
    if (parsed.protocol === 'http:') {
      return parsed.hostname === 'localhost' || parsed.hostname === '127.0.0.1'
    }
    return false
  } catch {
    return false
  }
}

/**
 * Validate a parent-relayed `brick-club:device-orientation` MessageEvent and
 * return `{ beta, gamma }`, or `null` when untrusted or malformed.
 */
export function extractRelayedOrientation(event) {
  if (!event || !isAllowedClubOrigin(event.origin)) return null
  const data = event.data
  if (!data || typeof data !== 'object' || data.type !== CLUB_DEVICE_ORIENTATION_TYPE) {
    return null
  }
  const hasBeta = typeof data.beta === 'number' && Number.isFinite(data.beta)
  const hasGamma = typeof data.gamma === 'number' && Number.isFinite(data.gamma)
  if (!hasBeta && !hasGamma) return null
  return {
    beta: hasBeta ? data.beta : null,
    gamma: hasGamma ? data.gamma : null,
  }
}

/**
 * Extract and normalize a `#b/<base64url>` build fragment from any hash string.
 */
export function normalizeCarriedHash(rawHash) {
  const str = String(rawHash ?? '').trim()
  if (!str) return null
  const hashIdx = str.indexOf('#')
  const body = (hashIdx >= 0 ? str.slice(hashIdx + 1) : str).trim()
  if (!body) return null
  const segments = body.split('&')
  for (const seg of segments) {
    const clean = seg.trim()
    if (clean.startsWith('b/') && clean.length > 2) {
      return `#${clean}`
    }
  }
  return null
}

/**
 * Resolve the target origin for `window.parent.postMessage`.
 */
export function resolveClubParentOrigin(win = globalThis.window, doc = globalThis.document) {
  const referrer = typeof doc?.referrer === 'string' ? doc.referrer : ''
  if (referrer) {
    try {
      const refOrigin = new URL(referrer).origin
      if (isAllowedClubOrigin(refOrigin)) return refOrigin
    } catch {
      // Fall through to host check / default origin.
    }
  }
  const hostname = String(win?.location?.hostname || '').toLowerCase()
  if (hostname === 'localhost' || hostname === '127.0.0.1') {
    return '*'
  }
  return DEFAULT_CLUB_ORIGIN
}

/**
 * Wire `ports.carryBuildToClub` to send `brick-club:carry-build` messages
 * when the game is embedded inside a parent iframe.
 */
export function setupClubBridge(
  ports,
  { win = globalThis.window, doc = globalThis.document } = {},
) {
  ports?.carryBuildToClub?.subscribe((payload) => {
    if (!win || !win.parent || win.parent === win) return
    const game = String(payload?.game || '').toLowerCase().trim()
    if (!ALLOWED_GAMES.has(game)) return
    const hash = normalizeCarriedHash(payload?.hash)
    if (!hash) return
    const title = String(payload?.title ?? '').trim().slice(0, MAX_TITLE_LENGTH)
    const targetOrigin = resolveClubParentOrigin(win, doc)
    try {
      win.parent.postMessage(
        {
          type: 'brick-club:carry-build',
          game,
          hash,
          title,
        },
        targetOrigin,
      )
    } catch (err) {
      console.warn('[club-bridge] postMessage failed:', err)
    }
  })
}
