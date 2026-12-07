import assert from 'node:assert/strict'
import test from 'node:test'
import { isFullscreen, isFullscreenSupported, setupFullscreen, toggleFullscreen } from './fullscreen.js'

function createDoc({ webkitOnly = false, supported = true } = {}) {
  const listeners = new Map()
  let reqCount = 0
  let exitCount = 0

  const doc = {
    fullscreenElement: null,
    webkitFullscreenElement: null,
    fullscreenEnabled: supported && !webkitOnly,
    webkitFullscreenEnabled: supported && webkitOnly,
    documentElement: {},
    addEventListener(type, fn) {
      if (!listeners.has(type)) listeners.set(type, new Set())
      listeners.get(type).add(fn)
    },
    removeEventListener(type, fn) {
      listeners.get(type)?.delete(fn)
    },
    emit(type) {
      for (const fn of listeners.get(type) ?? []) fn()
    },
  }

  if (supported && !webkitOnly) {
    doc.documentElement.requestFullscreen = () => {
      reqCount += 1
      doc.fullscreenElement = doc.documentElement
      doc.emit('fullscreenchange')
      return Promise.resolve()
    }
    doc.exitFullscreen = () => {
      exitCount += 1
      doc.fullscreenElement = null
      doc.emit('fullscreenchange')
      return Promise.resolve()
    }
  } else if (supported && webkitOnly) {
    doc.documentElement.webkitRequestFullscreen = () => {
      reqCount += 1
      doc.webkitFullscreenElement = doc.documentElement
      doc.emit('webkitfullscreenchange')
    }
    doc.webkitExitFullscreen = () => {
      exitCount += 1
      doc.webkitFullscreenElement = null
      doc.emit('webkitfullscreenchange')
    }
  }

  return { doc, counts: () => ({ reqCount, exitCount }) }
}

test('toggleFullscreen enters and exits standard fullscreen', () => {
  const { doc, counts } = createDoc()
  assert.equal(isFullscreenSupported(doc), true)
  assert.equal(isFullscreen(doc), false)

  assert.equal(toggleFullscreen(doc), true)
  assert.equal(isFullscreen(doc), true)
  assert.equal(counts().reqCount, 1)

  assert.equal(toggleFullscreen(doc), true)
  assert.equal(isFullscreen(doc), false)
  assert.equal(counts().exitCount, 1)
})

test('toggleFullscreen supports Safari WebKit prefixed fullscreen', () => {
  const { doc, counts } = createDoc({ webkitOnly: true })
  assert.equal(isFullscreenSupported(doc), true)
  assert.equal(isFullscreen(doc), false)

  assert.equal(toggleFullscreen(doc), true)
  assert.equal(isFullscreen(doc), true)
  assert.equal(counts().reqCount, 1)

  assert.equal(toggleFullscreen(doc), true)
  assert.equal(isFullscreen(doc), false)
  assert.equal(counts().exitCount, 1)
})

test('setupFullscreen wires toggleFullscreen and emits fullscreenChanged events', () => {
  const { doc } = createDoc({ webkitOnly: true })
  const emitted = []
  let subscriber = null
  const ports = {
    toggleFullscreen: {
      subscribe(fn) {
        subscriber = fn
      },
    },
    fullscreenChanged: {
      send(val) {
        emitted.push(val)
      },
    },
  }

  const cleanup = setupFullscreen(ports, { doc })
  assert.deepEqual(emitted, [false])

  subscriber()
  assert.deepEqual(emitted, [false, true])

  subscriber()
  assert.deepEqual(emitted, [false, true, false])

  cleanup()
  doc.webkitFullscreenElement = doc.documentElement
  doc.emit('webkitfullscreenchange')
  assert.deepEqual(emitted, [false, true, false])
})
