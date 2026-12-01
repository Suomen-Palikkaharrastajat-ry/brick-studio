// Unit tests of the base audio engine's loop helpers, VoicePool, iOS
// 'interrupted' resume, visibility suspend, and UI click SFX filtering.
import assert from 'node:assert/strict'
import test from 'node:test'
import {
  BaseAudioEngine,
  NO_CLICK_SFX_ATTRIBUTE,
  VoicePool,
  attachUiClickSfx,
  attachVisibilitySuspend,
  createNoiseLoop,
  createOscillatorLoop,
  isDocumentHidden,
  shouldPlayClickSfx,
} from './audio-engine.js'

function param(value = 0) {
  return { value }
}

function node(kind, extra = {}) {
  return {
    kind,
    connections: [],
    started: false,
    connect(target) {
      this.connections.push(target)
    },
    start() {
      this.started = true
    },
    ...extra,
  }
}

function fakeContext() {
  return {
    createBufferSource: () => node('source', { buffer: null, loop: false }),
    createBiquadFilter: () => node('filter', { type: 'lowpass', frequency: param(350), Q: param(1) }),
    createGain: () => node('gain', { gain: param(1) }),
    createOscillator: () => node('osc', { type: 'sine', frequency: param(440) }),
  }
}

test('a noise loop runs the buffer through the filter into a silent gain', () => {
  const ctx = fakeContext()
  const out = node('destination')
  const buffer = { samples: 1 }
  const { source, filter, level } = createNoiseLoop(ctx, buffer, out, {
    type: 'bandpass',
    frequency: 320,
    Q: 0.8,
  })
  assert.equal(source.buffer, buffer)
  assert.equal(source.loop, true)
  assert.equal(source.started, true)
  assert.deepEqual(source.connections, [filter])
  assert.equal(filter.type, 'bandpass')
  assert.equal(filter.frequency.value, 320)
  assert.equal(filter.Q.value, 0.8)
  assert.deepEqual(filter.connections, [level])
  assert.equal(level.gain.value, 0)
  assert.deepEqual(level.connections, [out])
})

test('a noise loop without Q keeps the filter default', () => {
  const { filter } = createNoiseLoop(fakeContext(), {}, node('destination'), {
    type: 'lowpass',
    frequency: 120,
  })
  assert.equal(filter.Q.value, 1)
})

test('an oscillator loop feeds a silent gain', () => {
  const out = node('destination')
  const { osc, level } = createOscillatorLoop(fakeContext(), out, { type: 'triangle', frequency: 42 })
  assert.equal(osc.type, 'triangle')
  assert.equal(osc.frequency.value, 42)
  assert.equal(osc.started, true)
  assert.deepEqual(osc.connections, [level])
  assert.equal(level.gain.value, 0)
  assert.deepEqual(level.connections, [out])
})

test('BaseAudioEngine resumes an iOS interrupted context as well as suspended', () => {
  const prevWin = globalThis.window
  let resumed = 0
  globalThis.window = { AudioContext: function Fake() {} }
  try {
    const engine = new BaseAudioEngine(false)
    engine.ctx = {
      state: 'interrupted',
      resume: () => {
        resumed += 1
        return Promise.resolve()
      },
    }
    engine.ensureContext()
    assert.equal(resumed, 1)
    engine.ctx.state = 'suspended'
    engine.ensureContext()
    assert.equal(resumed, 2)
  } finally {
    globalThis.window = prevWin
  }
})

test('attachVisibilitySuspend suspends the context and notifies onHidden when hidden', () => {
  let suspended = 0
  let hiddenCalled = 0
  let listener = null
  const doc = {
    hidden: false,
    addEventListener: (type, fn) => {
      if (type === 'visibilitychange') listener = fn
    },
  }
  const engine = {
    ctx: {
      suspend: () => {
        suspended += 1
        return Promise.resolve()
      },
    },
  }
  attachVisibilitySuspend(engine, {
    doc,
    onHidden: () => {
      hiddenCalled += 1
    },
  })
  assert.equal(isDocumentHidden(doc), false)
  listener()
  assert.equal(suspended, 0)
  doc.hidden = true
  assert.equal(isDocumentHidden(doc), true)
  listener()
  assert.equal(suspended, 1)
  assert.equal(hiddenCalled, 1)
})

test('shouldPlayClickSfx respects data-no-click-sfx and disabled controls', () => {
  const mk = ({ interactive = true, disabled = false, suppressed = false } = {}) => ({
    closest: (selector) => {
      if (selector.includes(NO_CLICK_SFX_ATTRIBUTE)) return suppressed ? {} : null
      return interactive ? { disabled } : null
    },
  })
  assert.equal(shouldPlayClickSfx(mk()), true)
  assert.equal(shouldPlayClickSfx(mk({ disabled: true })), false)
  assert.equal(shouldPlayClickSfx(mk({ suppressed: true })), false)
  assert.equal(shouldPlayClickSfx(mk({ interactive: false })), false)

  const played = []
  let clickHandler = null
  const doc = { addEventListener: (type, fn) => { if (type === 'click') clickHandler = fn } }
  attachUiClickSfx({ playSfx: (s) => played.push(s) }, doc)
  clickHandler({ target: mk() })
  clickHandler({ target: mk({ suppressed: true }) })
  assert.deepEqual(played, ['click'])
})

test('VoicePool bounds voices, steals lowest priority oldest, and enforces minInterval', () => {
  const stolen = []
  const pool = new VoicePool({ maxVoices: 2, perKind: { splash: 2 }, minInterval: { splash: 0.1 }, grace: 0.25 })
  assert.ok(pool.request('splash', 0, { endsAt: 5, priority: 2, onEvict: (s) => stolen.push(['a', s]) }))
  assert.equal(pool.request('splash', 0.05, { endsAt: 5 }), null)
  assert.ok(pool.request('hit', 0.1, { endsAt: 5, priority: 1, onEvict: (s) => stolen.push(['b', s]) }))
  assert.ok(pool.request('hit', 0.2, { endsAt: 5, priority: 2 }))
  assert.deepEqual(stolen, [['b', true]])
  pool.clear()
  assert.equal(pool.size, 0)
})
