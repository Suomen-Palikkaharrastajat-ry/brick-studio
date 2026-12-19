const VALID_TIERS = new Set(['high', 'balanced', 'low'])
const VALID_MODES = new Set(['auto', 'high', 'balanced', 'low'])

/**
 * Read the persisted user graphics quality mode (`'auto'`, `'high'`,
 * `'balanced'`, or `'low'`). Falls back to `'auto'`.
 */
export function readQualityMode({ storageKey, storage = safeStorage() } = {}) {
  if (!storageKey) return 'auto'
  try {
    const saved = storage?.getItem?.(storageKey)
    if (VALID_MODES.has(saved)) return saved
  } catch {
    // Storage blocked: fall back to auto.
  }
  return 'auto'
}

/**
 * Remove a legacy persisted quality tier key so players previously stuck at
 * `'low'` from an automatic step-down start fresh in `'auto'`.
 */
export function clearLegacyQualityTier({ storageKey, storage = safeStorage() } = {}) {
  if (!storageKey) return
  try {
    storage?.removeItem?.(storageKey)
  } catch {
    // Storage blocked: nothing to clear.
  }
}

/**
 * Detect the initial graphics quality tier from safe mode, saved user
 * preference (`modeStorageKey` or legacy `storageKey`), or hardware heuristics
 * (deviceMemory, hardwareConcurrency, coarse pointer).
 */
export function detectInitialQuality({
  storageKey,
  modeStorageKey,
  safeMode = false,
  storage = safeStorage(),
  nav = typeof navigator !== 'undefined' ? navigator : undefined,
  matchMedia = typeof window !== 'undefined' ? window.matchMedia?.bind(window) : undefined,
} = {}) {
  if (safeMode) return 'low'

  if (modeStorageKey) {
    const savedMode = readQualityMode({ storageKey: modeStorageKey, storage })
    if (VALID_TIERS.has(savedMode)) return savedMode
  } else if (storageKey) {
    try {
      const saved = storage?.getItem?.(storageKey)
      if (VALID_TIERS.has(saved)) return saved
    } catch {
      // Storage blocked: fall back to hardware heuristics.
    }
  }

  const mem = typeof nav?.deviceMemory === 'number' ? nav.deviceMemory : null
  const cores = typeof nav?.hardwareConcurrency === 'number' ? nav.hardwareConcurrency : null
  const coarse = Boolean(matchMedia?.('(pointer: coarse)')?.matches)

  if ((mem !== null && mem <= 2) || (cores !== null && cores <= 2)) {
    return 'low'
  }
  if (coarse || (mem !== null && mem <= 4) || (cores !== null && cores <= 4)) {
    return 'balanced'
  }
  return 'high'
}

/**
 * Options for `installBufferCache` matching the quality tier.
 */
export function bufferCacheOptionsFor(tier) {
  if (tier === 'low') return { idleSweeps: 2 }
  if (tier === 'balanced') return { idleSweeps: 4 }
  return {}
}

/**
 * Sample JS heap and WebGL buffer cache pressure; returns `'memory'`,
 * `'meshes'`, or `null`.
 */
export function samplePressure({
  perf = typeof performance !== 'undefined' ? performance : undefined,
  bufferCache = globalThis.__brickWebglBufferCache,
  isCoarse = false,
} = {}) {
  const mem = perf?.memory
  if (mem && typeof mem.usedJSHeapSize === 'number' && typeof mem.jsHeapSizeLimit === 'number' && mem.jsHeapSizeLimit > 0) {
    if (mem.usedJSHeapSize / mem.jsHeapSizeLimit > 0.75) {
      return 'memory'
    }
  }

  const caches = Array.isArray(bufferCache?.caches) ? bufferCache.caches : []
  let totalMeshes = 0
  for (const cache of caches) {
    const stats = cache?.stats?.()
    if (typeof stats?.meshes === 'number') {
      totalMeshes += stats.meshes
    }
  }
  if (isCoarse && totalMeshes > 240) {
    return 'meshes'
  }

  return null
}

/**
 * Wire `qualityLoaded`, `qualityModeLoaded`, `qualityTierChanged`,
 * `setQualityMode`, and `qualityStepDown` ports and poll memory/mesh pressure
 * every `intervalMs` while visible.
 *
 * Only explicit `setQualityMode` changes persist to `localStorage`; automatic
 * runtime step-downs reported through `qualityTierChanged` only update the
 * session's `onLowMemory` hook.
 */
export function initQualityMonitor(
  ports,
  {
    storageKey,
    modeStorageKey,
    safeMode = false,
    initialTier = 'high',
    initialMode = 'auto',
    onLowMemory = () => {},
    storage = safeStorage(),
    doc = typeof document !== 'undefined' ? document : undefined,
    perf = typeof performance !== 'undefined' ? performance : undefined,
    bufferCache = globalThis.__brickWebglBufferCache,
    isCoarse = typeof window !== 'undefined' ? Boolean(window.matchMedia?.('(pointer: coarse)')?.matches) : false,
    intervalMs = 5000,
  } = {},
) {
  const modeKey = modeStorageKey || storageKey
  setTimeout(() => {
    ports?.qualityLoaded?.send(initialTier)
    ports?.qualityModeLoaded?.send(VALID_MODES.has(initialMode) ? initialMode : 'auto')
  }, 0)

  let lastReasonSent = null
  let lastSentAt = 0
  const stepDownCooldownMs = 10000
  ports?.qualityTierChanged?.subscribe((rawTier) => {
    try {
      const tier = VALID_TIERS.has(rawTier) ? rawTier : 'balanced'
      onLowMemory(tier === 'low')
    } catch (err) {
      console.warn('[brick-frame-game] qualityTierChanged handler failed', err)
    }
  })

  ports?.setQualityMode?.subscribe((rawMode) => {
    try {
      const mode = VALID_MODES.has(rawMode) ? rawMode : 'auto'
      if (VALID_TIERS.has(mode)) {
        onLowMemory(mode === 'low')
      }
      if (modeKey && !(safeMode && mode === 'low')) {
        try {
          storage?.setItem?.(modeKey, mode)
        } catch {
          // Storage blocked: keep for this session only.
        }
      }
    } catch (err) {
      console.warn('[brick-frame-game] setQualityMode handler failed', err)
    }
  })

  const checkNow = () => {
    if (doc?.visibilityState === 'hidden') return null
    const reason = samplePressure({ perf, bufferCache, isCoarse })
    if (!reason) {
      lastReasonSent = null
      return null
    }
    const now = Date.now()
    if (reason !== lastReasonSent || now - lastSentAt >= stepDownCooldownMs) {
      lastReasonSent = reason
      lastSentAt = now
      ports?.qualityStepDown?.send(reason)
    }
    return reason
  }

  const timer = setInterval(checkNow, intervalMs)
  return {
    checkNow,
    stop: () => clearInterval(timer),
  }
}

function safeStorage() {
  try {
    return typeof window !== 'undefined' ? window.localStorage : null
  } catch {
    return null
  }
}
