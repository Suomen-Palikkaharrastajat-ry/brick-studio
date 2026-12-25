// Shared postMessage bridge between embedded Brick Family games/workbenches
// and a parent Brick Club (`kerhotila.palikkaharrastajat.fi`) host:
//   - `brick-club:carry-build` (iframe -> parent): hand a `#b/...` build to carry
//   - `brick-club:session-state` (iframe -> parent): report live room/city/competition
//   - `brick-club:visitor-context` (parent -> iframe): pass visitor nickname & locale
//   - `brick-club:device-orientation` (parent -> iframe): iOS tilt-steering relay

const ALLOWED_GAMES = new Set(['racer', 'sails', 'city', 'play'])
const ALLOWED_SESSION_KINDS = new Set(['room', 'city', 'competition', 'watch', 'grid'])
const SESSION_CODE_RE = /^[A-Za-z0-9]{4,16}$/
const DEFAULT_CLUB_ORIGIN = 'https://kerhotila.palikkaharrastajat.fi'
const MAX_TITLE_LENGTH = 60
const MAX_NAME_LENGTH = 24
const MAX_SESSION_HASH_LENGTH = 96

export const CLUB_CARRY_BUILD_TYPE = 'brick-club:carry-build'
export const CLUB_DEVICE_ORIENTATION_TYPE = 'brick-club:device-orientation'
export const CLUB_SESSION_STATE_TYPE = 'brick-club:session-state'
export const CLUB_VISITOR_CONTEXT_TYPE = 'brick-club:visitor-context'

function sanitizeClubName(raw) {
  const clean = String(raw ?? '')
    .replace(/[\u0000-\u001F\u007F]+/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
  if (!clean) return ''
  return Array.from(clean).slice(0, MAX_NAME_LENGTH).join('').trim()
}

function normalizeClubLang(raw) {
  const lower = String(raw ?? '').trim().toLowerCase()
  if (!lower) return ''
  return lower.startsWith('en') ? 'en' : 'fi'
}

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
 * Read initial Brick Club visitor context passed via URL query parameters
 * (`?embed=club&name=...&lang=fi`).
 */
export function readClubVisitorFromUrl(win = globalThis.window) {
  try {
    const search = String(win?.location?.search ?? '')
    if (!search) return { embedded: false, name: '', lang: '' }
    const params = new URLSearchParams(search)
    return {
      embedded: params.get('embed') === 'club',
      name: sanitizeClubName(params.get('name') ?? ''),
      lang: normalizeClubLang(params.get('lang') ?? ''),
    }
  } catch {
    return { embedded: false, name: '', lang: '' }
  }
}

/**
 * Validate a parent-sent `brick-club:visitor-context` MessageEvent and return
 * `{ name, lang, isMember }`, or `null` when untrusted or malformed.
 */
export function extractClubVisitorContext(event) {
  if (!event || !isAllowedClubOrigin(event.origin)) return null
  const data = event.data
  if (!data || typeof data !== 'object' || data.type !== CLUB_VISITOR_CONTEXT_TYPE) {
    return null
  }
  const name = sanitizeClubName(data.name)
  const lang = normalizeClubLang(data.lang)
  if (!name && !lang && typeof data.isMember !== 'boolean') return null
  return {
    name,
    lang,
    isMember: Boolean(data.isMember),
  }
}

/**
 * Subscribe to visitor context updates from a Brick Club parent (plus initial
 * URL `?name=` / `?lang=` parameters). Returns an unsubscribe function.
 */
export function setupClubVisitorListener(onVisitor, { win = globalThis.window } = {}) {
  if (typeof onVisitor !== 'function') return () => {}
  const initial = readClubVisitorFromUrl(win)
  if (initial.name || initial.lang) {
    try {
      onVisitor({ name: initial.name, lang: initial.lang, isMember: false })
    } catch {
      // ignore callback error
    }
  }
  if (!win || typeof win.addEventListener !== 'function') return () => {}
  const handler = (event) => {
    const ctx = extractClubVisitorContext(event)
    if (!ctx) return
    try {
      onVisitor(ctx)
    } catch {
      // ignore callback error
    }
  }
  win.addEventListener('message', handler)
  return () => {
    try {
      win.removeEventListener('message', handler)
    } catch {
      // ignore teardown error
    }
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
 * Send a validated `brick-club:carry-build` message to the parent Brick Club
 * window when embedded inside an iframe. Returns `true` if sent.
 */
export function postCarryBuildToClub(
  payload,
  { win = globalThis.window, doc = globalThis.document } = {},
) {
  if (!win || !win.parent || win.parent === win) return false
  const game = String(payload?.game || '').toLowerCase().trim()
  if (!ALLOWED_GAMES.has(game)) return false
  const hash = normalizeCarriedHash(payload?.hash)
  if (!hash) return false
  const title = String(payload?.title ?? '').trim().slice(0, MAX_TITLE_LENGTH)
  const targetOrigin = resolveClubParentOrigin(win, doc)
  try {
    win.parent.postMessage(
      {
        type: CLUB_CARRY_BUILD_TYPE,
        game,
        hash,
        title,
      },
      targetOrigin,
    )
    return true
  } catch (err) {
    console.warn('[club-bridge] postMessage failed:', err)
    return false
  }
}

/**
 * Report the active live multiplayer, city, competition, or watch session from
 * an embedded app to its parent Brick Club window. Pass `{ game, active: false }`
 * when leaving a session so Kerhotila clears the live room badge.
 */
export function postClubSessionState(
  session,
  { win = globalThis.window, doc = globalThis.document } = {},
) {
  if (!win || !win.parent || win.parent === win) return false
  const game = String(session?.game || '').toLowerCase().trim()
  if (!ALLOWED_GAMES.has(game)) return false

  const targetOrigin = resolveClubParentOrigin(win, doc)
  const active = Boolean(session?.active)
  if (!active) {
    try {
      win.parent.postMessage(
        {
          type: CLUB_SESSION_STATE_TYPE,
          game,
          active: false,
          kind: '',
          code: '',
          hash: '',
        },
        targetOrigin,
      )
      return true
    } catch {
      return false
    }
  }

  const kind = String(session?.kind || '').toLowerCase().trim()
  if (!ALLOWED_SESSION_KINDS.has(kind)) return false
  const code = String(session?.code || '').trim().toUpperCase()
  if (!SESSION_CODE_RE.test(code)) return false

  const rawHash = String(session?.hash || '').trim()
  const hash =
    rawHash.startsWith('#') && rawHash.length <= MAX_SESSION_HASH_LENGTH
      ? rawHash
      : kind === 'competition'
        ? `#/game/${code}`
        : kind === 'watch'
          ? `#/watch/${code}`
          : kind === 'grid'
            ? `#/grid/${code}`
            : `#room=${code}`

  try {
    win.parent.postMessage(
      {
        type: CLUB_SESSION_STATE_TYPE,
        game,
        active: true,
        kind,
        code,
        hash,
      },
      targetOrigin,
    )
    return true
  } catch (err) {
    console.warn('[club-bridge] session postMessage failed:', err)
    return false
  }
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
    postCarryBuildToClub(payload, { win, doc })
  })
}
