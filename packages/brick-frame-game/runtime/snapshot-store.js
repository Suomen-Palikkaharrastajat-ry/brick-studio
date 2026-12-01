// A short-lived (or persistent when `maxAgeMs = Infinity`) JSON snapshot
// store backed by localStorage, used for crash-resume state and saved voyages.
// Never throws on missing, sandboxed, or full storage.

const defaultStorageKey = 'brickGame.snapshot'

/** A snapshot older than this (ms) is not resumed by default. */
export const DEFAULT_MAX_AGE_MS = 30 * 60 * 1000

function defaultStorage() {
  try {
    return globalThis.localStorage ?? null
  } catch {
    return null
  }
}

/**
 * Create a snapshot store. `save(json)` stores a JSON string and returns
 * whether it was stored; `load()` returns the stored string or null;
 * `clear()` removes it. None of them throws.
 */
export function createSnapshotStore({
  storage = defaultStorage(),
  now = Date.now,
  key = defaultStorageKey,
  maxAgeMs = DEFAULT_MAX_AGE_MS,
} = {}) {
  const remove = () => {
    try {
      storage?.removeItem(key)
    } catch {
      // Nothing more can be done with storage that refuses the removal.
    }
  }

  return {
    save(json) {
      try {
        if (typeof json !== 'string' || json === '') return false
        if (!storage) return false
        storage.setItem(key, JSON.stringify({ json, savedAt: now() }))
        return true
      } catch {
        return false
      }
    },

    load() {
      try {
        const raw = storage?.getItem(key)
        if (raw == null) return null
        const record = JSON.parse(raw)
        const json = record && typeof record === 'object' ? record.json : undefined
        const savedAt = record && typeof record === 'object' ? record.savedAt : undefined
        if (typeof json !== 'string' || json === '' || !Number.isFinite(savedAt)) {
          remove()
          return null
        }
        const age = now() - savedAt
        if (age < 0 || age > maxAgeMs) {
          remove()
          return null
        }
        return json
      } catch {
        remove()
        return null
      }
    },

    clear() {
      remove()
    },
  }
}

export function createVoyageSnapshotStore(options = {}) {
  return createSnapshotStore({ key: 'sails.voyageSnapshot', ...options })
}
