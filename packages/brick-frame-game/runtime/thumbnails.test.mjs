import { test } from 'node:test'
import assert from 'node:assert/strict'
import { initGameThumbnails } from './thumbnails.js'

function port() {
  const listeners = []
  return {
    subscribe: (f) => listeners.push(f),
    send: (v) => listeners.forEach((f) => f(v)),
    listeners,
  }
}

test('a model picture is not held up by part pictures that are still loading', async () => {
  const fetched = []
  const realFetch = globalThis.fetch
  // Part files never answer; the model's own brick does.
  globalThis.fetch = (url) => {
    fetched.push(String(url))
    if (String(url).includes('hullbrick')) {
      return Promise.resolve(new Response('0 Model brick\n', { status: 200, headers: { 'content-type': 'text/plain' } }))
    }
    return new Promise(() => {})
  }
  try {
    const ports = {
      requestThumbnails: port(),
      thumbnailLoaded: port(),
      requestModelThumbnails: port(),
      modelThumbnailLoaded: port(),
    }
    await initGameThumbnails(ports, 'https://catalog.test/raw')
    ports.requestThumbnails.send([{ file: 'stuckpart.dat', color: 4, rgb: [1, 0, 0] }])
    ports.requestModelThumbnails.send([
      { key: 'hull:test', text: '1 70 0 0 0 1 0 0 0 1 0 0 0 1 hullbrick.dat', colours: [] },
    ])
    await new Promise((r) => setTimeout(r, 50))
    assert.ok(
      fetched.some((u) => u.includes('hullbrick.dat')),
      `the model's brick was fetched from the catalog (fetched: ${fetched.join(', ')})`,
    )
  } finally {
    globalThis.fetch = realFetch
  }
})

test('only the ports an app declares are wired', async () => {
  const models = { requestModelThumbnails: port(), modelThumbnailLoaded: port() }
  await initGameThumbnails(models, 'https://catalog.test/raw')
  assert.equal(models.requestModelThumbnails.listeners.length, 1)
  await initGameThumbnails({}, 'https://catalog.test/raw')
})
