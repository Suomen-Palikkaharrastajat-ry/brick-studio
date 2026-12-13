import test from 'node:test'
import assert from 'node:assert/strict'
import { bufferCacheOptionsFor, detectInitialQuality, initQualityMonitor, samplePressure } from './quality-monitor.js'

test('detectInitialQuality honors safeMode, saved tier, and hardware heuristics', () => {
  assert.equal(detectInitialQuality({ safeMode: true, nav: { deviceMemory: 16, hardwareConcurrency: 12 } }), 'low')

  const storage = { getItem: (k) => (k === 'test.key' ? 'balanced' : null) }
  assert.equal(detectInitialQuality({ storageKey: 'test.key', storage, nav: { deviceMemory: 16, hardwareConcurrency: 12 } }), 'balanced')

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

test('samplePressure detects heap memory pressure and coarse mesh buildup', () => {
  assert.equal(samplePressure({ perf: { memory: { usedJSHeapSize: 80, jsHeapSizeLimit: 100 } } }), 'memory')
  assert.equal(
    samplePressure({
      perf: { memory: { usedJSHeapSize: 20, jsHeapSizeLimit: 100 } },
      bufferCache: { caches: [{ stats: () => ({ meshes: 125 }) }] },
      isCoarse: true,
    }),
    'meshes',
  )
  assert.equal(
    samplePressure({
      perf: { memory: { usedJSHeapSize: 20, jsHeapSizeLimit: 100 } },
      bufferCache: { caches: [{ stats: () => ({ meshes: 125 }) }] },
      isCoarse: false,
    }),
    null,
  )
})

test('initQualityMonitor forwards tier changes, lowMemory callback, and step-down once per reason', async () => {
  const sent = []
  let tierSub = null
  const saved = new Map()
  let lowMemState = null

  const ports = {
    qualityLoaded: { send: (v) => sent.push(['loaded', v]) },
    qualityStepDown: { send: (v) => sent.push(['stepDown', v]) },
    qualityTierChanged: { subscribe: (fn) => { tierSub = fn } },
  }

  const monitor = initQualityMonitor(ports, {
    storageKey: 'test.tier',
    initialTier: 'balanced',
    onLowMemory: (v) => { lowMemState = v },
    storage: { setItem: (k, v) => saved.set(k, v) },
    perf: { memory: { usedJSHeapSize: 90, jsHeapSizeLimit: 100 } },
    doc: { visibilityState: 'visible' },
    intervalMs: 60_000,
  })

  await new Promise((r) => setTimeout(r, 10))
  assert.deepEqual(sent[0], ['loaded', 'balanced'])

  tierSub('low')
  assert.equal(lowMemState, true)
  assert.equal(saved.get('test.tier'), 'low')

  assert.equal(monitor.checkNow(), 'memory')
  assert.equal(monitor.checkNow(), 'memory')
  assert.equal(sent.filter(([k]) => k === 'stepDown').length, 1)
  monitor.stop()
})
