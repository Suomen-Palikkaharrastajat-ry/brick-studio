import assert from 'node:assert/strict'
import test from 'node:test'
import { FULLSCREEN_PROMPTED_KEY, createFullscreenPrompt } from './fullscreen-prompt.js'

function createFakeDom({ fullscreenElement = null, fullscreenEnabled = true } = {}) {
  const docListeners = new Map()
  const winListeners = new Map()
  const children = []
  let fsRequested = 0

  function makeEl(tag) {
    const listeners = new Map()
    const attrs = new Map()
    const el = {
      tagName: tag.toUpperCase(),
      textContent: '',
      type: '',
      style: { cssText: '' },
      children: [],
      setAttribute(k, v) {
        attrs.set(k, String(v))
      },
      getAttribute(k) {
        return attrs.get(k) ?? null
      },
      appendChild(child) {
        this.children.push(child)
        child.parent = this
      },
      remove() {
        const idx = children.indexOf(this)
        if (idx >= 0) children.splice(idx, 1)
      },
      addEventListener(type, fn) {
        if (!listeners.has(type)) listeners.set(type, new Set())
        listeners.get(type).add(fn)
      },
      click() {
        for (const fn of listeners.get('click') ?? []) fn()
      },
    }
    return el
  }

  const doc = {
    fullscreenElement,
    webkitFullscreenElement: null,
    fullscreenEnabled,
    documentElement: {
      requestFullscreen() {
        fsRequested += 1
        return Promise.resolve()
      },
    },
    body: {
      appendChild(child) {
        children.push(child)
      },
    },
    createElement: makeEl,
    addEventListener(type, fn) {
      if (!docListeners.has(type)) docListeners.set(type, new Set())
      docListeners.get(type).add(fn)
    },
    removeEventListener(type, fn) {
      docListeners.get(type)?.delete(fn)
    },
    emit(type, evt = {}) {
      for (const fn of docListeners.get(type) ?? []) fn(evt)
    },
  }

  const win = {
    addEventListener(type, fn) {
      if (!winListeners.has(type)) winListeners.set(type, new Set())
      winListeners.get(type).add(fn)
    },
    removeEventListener(type, fn) {
      winListeners.get(type)?.delete(fn)
    },
    emit(type, evt = {}) {
      for (const fn of winListeners.get(type) ?? []) fn(evt)
    },
  }

  const store = new Map()
  const storage = {
    getItem: (k) => store.get(k) ?? null,
    setItem: (k, v) => store.set(k, String(v)),
  }

  return {
    doc,
    win,
    storage,
    children,
    store,
    getFsRequested: () => fsRequested,
  }
}

test('createFullscreenPrompt prompts once per session, triggers requestFullscreen on click, and respects language', () => {
  const env = createFakeDom()
  const prompt = createFullscreenPrompt({
    doc: env.doc,
    win: env.win,
    storage: env.storage,
    readLanguage: () => 'en',
  })

  assert.equal(prompt.promptOnce(), true)
  assert.equal(env.children.length, 1)
  assert.equal(env.store.get(FULLSCREEN_PROMPTED_KEY), '1')

  const banner = env.children[0]
  assert.equal(banner.getAttribute('data-testid'), 'gamepad-fullscreen-prompt')
  assert.ok(banner.children[0].textContent.includes('Xbox controller connected'))
  assert.equal(banner.children[1].textContent, 'Fullscreen')

  // Second prompt in the same session is suppressed
  assert.equal(prompt.promptOnce(), false)

  // Clicking Fullscreen triggers requestFullscreen and dismisses banner
  banner.children[1].click()
  assert.equal(env.getFsRequested(), 1)
  assert.equal(env.children.length, 0)
})

test('createFullscreenPrompt skips when already fullscreen or unsupported and dismisses on Escape', () => {
  const alreadyFs = createFakeDom({ fullscreenElement: {} })
  const p1 = createFullscreenPrompt({
    doc: alreadyFs.doc,
    win: alreadyFs.win,
    storage: alreadyFs.storage,
    readLanguage: () => 'fi',
  })
  assert.equal(p1.promptOnce(), false)
  assert.equal(alreadyFs.children.length, 0)

  const fiEnv = createFakeDom()
  const p2 = createFullscreenPrompt({
    doc: fiEnv.doc,
    win: fiEnv.win,
    storage: fiEnv.storage,
    readLanguage: () => 'fi',
  })
  assert.equal(p2.promptOnce(), true)
  assert.ok(fiEnv.children[0].children[0].textContent.includes('Xbox-ohjain yhdistetty'))
  fiEnv.win.emit('keydown', { key: 'Escape' })
  assert.equal(fiEnv.children.length, 0)
})
