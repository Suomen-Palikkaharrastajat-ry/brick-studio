import test from 'node:test'
import assert from 'node:assert/strict'
import {
  bufferCacheOptionsFor,
  clearLegacyQualityTier,
  detectInitialQuality,
  initQualityMonitor,
  readQualityMode,
  samplePressure,
} from './quality-monitor.js'

test('readQualityMode and clearLegacyQualityTier handle saved values safely', () => {
  const store = new Map([['test.mode', 'high'], ['test.legacy', 'low']])
  const storage = {
    getItem: (k) => store.get(k) ?? null,
    removeItem: (k) => store.delete(k),
  }

  assert.equal(readQualityMode({ storageKey: 'test.mode', storage }), 'high')
  assert.equal(readQualityMode({ storageKey: 'missing', storage }), 'auto')
  store.set('test.bad', 'ultra')
  assert.equal(readQualityMode({ storageKey: 'test.bad', storage }), 'auto')

  clearLegacyQualityTier({ storageKey: 'test.legacy', storage })
  assert.equal(store.has('test.legacy'), false)
})

test('detectInitialQuality honors safeMode, modeStorageKey, legacy storageKey, and hardware heuristics', () => {
  assert.equal(detectInitialQuality({ safeMode: true, nav: { deviceMemory: 16, hardwareConcurrency: 12 } }), 'low')

  const legacyStorage = { getItem: (k) => (k === 'test.key' ? 'balanced' : null) }
  assert.equal(detectInitialQuality({ storageKey: 'test.key', storage: legacyStorage, nav: { deviceMemory: 16, hardwareConcurrency: 12 } }), 'balanced')

  const modeStorage = { getItem: (k) => (k === 'test.mode' ? 'high' : 'low') }
  assert.equal(
    detectInitialQuality({
      storageKey: 'test.legacy',
      modeStorageKey: 'test.mode',
      storage: modeStorage,
      nav: { deviceMemory: 4, hardwareConcurrency: 4 },
      matchMedia: () => ({ matches: true }),
    }),
    'high',
  )

  const autoModeStorage = { getItem: (k) => (k === 'test.mode' ? 'auto' : 'low') }
  assert.equal(
    detectInitialQuality({
      storageKey: 'test.legacy',
      modeStorageKey: 'test.mode',
      storage: autoModeStorage,
      nav: { deviceMemory: 8, hardwareConcurrency: 8 },
      matchMedia: () => ({ matches: true }),
    }),
    'balanced',
  )

  assert.equal(detectInitialQuality({ nav: { deviceMemory: 2, hardwareConcurrency: 8 } }), 'low')
  assert.equal(detectInitialQuality({ nav: { deviceMemory: 8, hardwareConcurrency: 4 } }), 'balanced')
  assert.equal(detectInitialQuality({ nav: { deviceMemory: 8, hardwareConcurrency: 8 }, matchMedia: () => ({ matches: true }) }), 'balanced')
  assert.equal(detectInitialQuality({ nav: { deviceMemory: 8, hardwareConcurrency: 8 }, matchMedia: () => ({ matches: false }) }), 'high')
})

test('bufferCacheOptionsFor tunes idleSweeps by tier', () => {
  assert.deepEqual(bufferCacheOptionsFor('low'), { idleSweeps: 2 })
  assert.deepEqual(bufferCacheOptionsFor('balanced'), { idleSweeps: 4 })
  assert.deepEqual(bufferCacheOptionsFor('high'), {})
})

test('samplePressure detects heap memory pressure and coarse mesh buildup above 240', () => {
  assert.equal(samplePressure({ perf: { memory: { usedJSHeapSize: 80, jsHeapSizeLimit: 100 } } }), 'memory')
  assert.equal(
    samplePressure({
      perf: { memory: { usedJSHeapSize: 20, jsHeapSizeLimit: 100 } },
      bufferCache: { caches: [{ stats: () => ({ meshes: 180 }) }] },
      isCoarse: true,
    }),
    null,
  )
  assert.equal(
    samplePressure({
      perf: { memory: { usedJSHeapSize: 20, jsHeapSizeLimit: 100 } },
      bufferCache: { caches: [{ stats: () => ({ meshes: 245 }) }] },
      isCoarse: true,
    }),
    'meshes',
  )
  assert.equal(
    samplePressure({
      perf: { memory: { usedJSHeapSize: 20, jsHeapSizeLimit: 100 } },
      bufferCache: { caches: [{ stats: () => ({ meshes: 245 }) }] },
      isCoarse: false,
    }),
    null,
  )
})

test('initQualityMonitor keeps auto step-downs session-only and persists explicit setQualityMode', async () => {
  const sent = []
  let tierSub = null
  let modeSub = null
  const saved = new Map()
  let lowMemState = null

  const ports = {
    qualityLoaded: { send: (v) => sent.push(['loaded', v]) },
    qualityModeLoaded: { send: (v) => sent.push(['modeLoaded', v]) },
    qualityStepDown: { send: (v) => sent.push(['stepDown', v]) },
    qualityTierChanged: { subscribe: (fn) => { tierSub = fn } },
    setQualityMode: { subscribe: (fn) => { modeSub = fn } },
  }

  const monitor = initQualityMonitor(ports, {
    modeStorageKey: 'test.mode',
    initialTier: 'balanced',
    initialMode: 'auto',
    onLowMemory: (v) => { lowMemState = v },
    storage: { setItem: (k, v) => saved.set(k, v) },
    perf: { memory: { usedJSHeapSize: 90, jsHeapSizeLimit: 100 } },
    doc: { visibilityState: 'visible' },
    intervalMs: 60_000,
  })

  await new Promise((r) => setTimeout(r, 10))
  assert.deepEqual(sent[0], ['loaded', 'balanced'])
  assert.deepEqual(sent[1], ['modeLoaded', 'auto'])

  tierSub('low')
  assert.equal(lowMemState, true)
  assert.equal(saved.has('test.mode'), false)

  modeSub('high')
  assert.equal(lowMemState, false)
  assert.equal(saved.get('test.mode'), 'high')

  assert.equal(monitor.checkNow(), 'memory')
  assert.equal(monitor.checkNow(), 'memory')
  assert.equal(sent.filter(([k]) => k === 'stepDown').length, 1)
  monitor.stop()
})
