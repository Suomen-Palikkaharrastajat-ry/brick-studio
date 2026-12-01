import { test } from 'node:test'
import assert from 'node:assert/strict'
import { DEFAULT_MAX_AGE_MS, createSnapshotStore, createVoyageSnapshotStore } from './snapshot-store.js'

const KEY = 'sails.voyageSnapshot'
const JSON_TEXT = '{"version":1,"voyage":"sea"}'

function memoryStorage(initial = {}) {
  const data = { ...initial }
  return {
    data,
    getItem: (k) => (k in data ? data[k] : null),
    setItem: (k, v) => {
      data[k] = String(v)
    },
    removeItem: (k) => {
      delete data[k]
    },
  }
}

const throwingStorage = {
  getItem() {
    throw new Error('SecurityError')
  },
  setItem() {
    throw new Error('QuotaExceededError')
  },
  removeItem() {
    throw new Error('SecurityError')
  },
}

function setup({ storage = memoryStorage(), start = 1_000_000, maxAgeMs } = {}) {
  let clock = start
  const store = createVoyageSnapshotStore({ storage, now: () => clock, maxAgeMs })
  return { storage, store, advance: (ms) => (clock += ms), setClock: (t) => (clock = t) }
}

test('save then load returns the same string', () => {
  const { storage, store } = setup()
  assert.equal(store.save(JSON_TEXT), true)
  assert.deepEqual(JSON.parse(storage.data[KEY]).json, JSON_TEXT)
  assert.equal(store.load(), JSON_TEXT)
})

test('load after maxAgeMs returns null and drops the entry', () => {
  const { storage, store, advance } = setup()
  store.save(JSON_TEXT)
  advance(DEFAULT_MAX_AGE_MS)
  assert.equal(store.load(), JSON_TEXT)
  advance(1)
  assert.equal(store.load(), null)
  assert.equal(KEY in storage.data, false)
})

test('a savedAt in the future returns null and drops the entry', () => {
  const { storage, store, setClock } = setup({ start: 5_000_000 })
  store.save(JSON_TEXT)
  setClock(4_000_000)
  assert.equal(store.load(), null)
  assert.equal(KEY in storage.data, false)
})

test('corrupt or unusable entries are dropped', () => {
  for (const bad of ['{not json', JSON.stringify({ savedAt: 1 }), JSON.stringify({ json: '', savedAt: 1 })]) {
    const storage = memoryStorage({ [KEY]: bad })
    assert.equal(setup({ storage }).store.load(), null)
    assert.equal(KEY in storage.data, false)
  }
})

test('throwing or missing storage never throws', () => {
  const { store } = setup({ storage: throwingStorage })
  assert.equal(store.save(JSON_TEXT), false)
  assert.equal(store.load(), null)
  assert.doesNotThrow(() => store.clear())
  const none = createSnapshotStore({ storage: null, now: () => 0 })
  assert.equal(none.save(JSON_TEXT), false)
  assert.equal(none.load(), null)
})

test('a custom key keeps snapshots apart', () => {
  const storage = memoryStorage()
  const a = createSnapshotStore({ storage, now: () => 0, key: 'a' })
  const b = createSnapshotStore({ storage, now: () => 0, key: 'b' })
  a.save('one')
  assert.equal(b.load(), null)
  assert.equal(a.load(), 'one')
})
