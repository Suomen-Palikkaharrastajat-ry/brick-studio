/**
 * Base procedural Web Audio synthesizer for Brick Game family.
 * Zero external sound assets: provides AudioContext lifecycle, pink noise buffer,
 * master gain ramping, unlock handlers, voice pooling, visibility suspend,
 * click-SFX filtering, and tone synthesis primitives.
 */

export const NO_CLICK_SFX_ATTRIBUTE = 'data-no-click-sfx'

const CLICK_TARGETS =
  'button, [role="button"], a[href], summary, select, input[type="checkbox"], input[type="radio"]'

/**
 * Voice bookkeeping for game synthesizers, kept free of Web Audio so it can be
 * unit-tested. Bounds concurrent voices globally (`maxVoices`), per `kind`
 * (`perKind`), and by minimum start spacing (`minInterval`).
 */
export class VoicePool {
  constructor({ maxVoices = 12, perKind = {}, minInterval = {}, grace = 0.25 } = {}) {
    this.maxVoices = maxVoices
    this.perKind = perKind
    this.minInterval = minInterval
    this.grace = grace
    this.voices = []
    this.lastStart = new Map()
    this.nextId = 1
  }

  get size() {
    return this.voices.length
  }

  countOf(kind) {
    let n = 0
    for (const v of this.voices) if (v.kind === kind) n++
    return n
  }

  /** Drop voices whose planned end (plus a grace period) has passed. */
  prune(now) {
    const keep = []
    for (const v of this.voices) {
      if (v.endsAt + this.grace > now) keep.push(v)
      else v.onEvict?.(false)
    }
    this.voices = keep
  }

  /**
   * Ask for a slot. Returns `null` when the sound should not play (too soon
   * after the last of its kind, or the pool is full of more important
   * voices); otherwise a voice id, after stealing whatever had to make room.
   */
  request(kind, now, { endsAt = now + 1, priority = 1, onEvict } = {}) {
    this.prune(now)

    const gap = this.minInterval[kind]
    const last = this.lastStart.get(kind)
    if (typeof gap === 'number' && last !== undefined && now - last < gap) return null

    const kindCap = this.perKind[kind]
    if (typeof kindCap === 'number') {
      if (kindCap <= 0) return null
      while (this.countOf(kind) >= kindCap) {
        const oldest = this.voices.find((v) => v.kind === kind)
        this.steal(oldest)
      }
    }

    while (this.voices.length >= this.maxVoices) {
      const victim = this.victim(priority)
      if (!victim) return null
      this.steal(victim)
    }

    const id = this.nextId++
    this.voices.push({ id, kind, startedAt: now, endsAt, priority, onEvict })
    this.lastStart.set(kind, now)
    return id
  }

  /** The voice to steal for a new one of `priority`: lowest priority, then oldest. */
  victim(priority) {
    let best = null
    for (const v of this.voices) {
      if (v.priority > priority) continue
      if (!best || v.priority < best.priority || (v.priority === best.priority && v.startedAt < best.startedAt)) {
        best = v
      }
    }
    return best
  }

  steal(voice) {
    if (!voice) return
    this.voices = this.voices.filter((v) => v !== voice)
    voice.onEvict?.(true)
  }

  /** The voice ended on its own: free its slot. */
  release(id) {
    this.voices = this.voices.filter((v) => v.id !== id)
  }

  /** Stop and forget every voice (e.g. on mute). */
  clear() {
    const all = this.voices
    this.voices = []
    for (const v of all) v.onEvict?.(true)
  }
}

/** Whether `doc` is currently hidden (safe when `doc` is missing). */
export function isDocumentHidden(doc = globalThis.document) {
  return Boolean(doc?.hidden)
}

/**
 * Suspend `engine.ctx` (and run optional `onHidden(engine)`) whenever `doc`
 * becomes hidden, saving battery and preventing stuck loops in the background.
 */
export function attachVisibilitySuspend(engine, { doc = globalThis.document, onHidden } = {}) {
  if (!doc?.addEventListener) return null
  const handler = () => {
    if (!doc.hidden || !engine?.ctx) return
    onHidden?.(engine)
    engine.ctx.suspend?.()?.catch?.(() => {})
  }
  doc.addEventListener('visibilitychange', handler)
  return handler
}

/** Whether a click on `target` should trigger a UI click sound effect. */
export function shouldPlayClickSfx(target) {
  if (!target?.closest) return false
  if (target.closest(`[${NO_CLICK_SFX_ATTRIBUTE}]`)) return false
  const el = target.closest(CLICK_TARGETS)
  return Boolean(el && !el.disabled)
}

/**
 * Play `'click'` on enabled interactive UI elements unless inside an element
 * marked with `data-no-click-sfx`.
 */
export function attachUiClickSfx(engine, doc = globalThis.document) {
  if (!doc?.addEventListener || !engine?.playSfx) return null
  const handler = (event) => {
    if (shouldPlayClickSfx(event?.target)) engine.playSfx('click')
  }
  doc.addEventListener('click', handler, { capture: true, passive: true })
  return handler
}

export function createPinkNoiseBuffer(ctx, durationSec = 2) {
  const sampleRate = ctx.sampleRate
  const bufferLen = Math.floor(sampleRate * durationSec)
  const noiseBuffer = ctx.createBuffer(1, bufferLen, sampleRate)
  const data = noiseBuffer.getChannelData(0)
  let b0 = 0
  let b1 = 0
  let b2 = 0
  for (let i = 0; i < bufferLen; i++) {
    const white = Math.random() * 2 - 1
    b0 = 0.99765 * b0 + white * 0.099046
    b1 = 0.963 * b1 + white * 0.2965164
    b2 = 0.57 * b2 + white * 1.0526913
    data[i] = Math.max(-1, Math.min(1, (b0 + b1 + b2 + white * 0.1848) * 0.16))
  }
  return noiseBuffer
}

/**
 * A continuous noise layer: `noiseBuffer` looping through a biquad filter
 * into its own gain, which starts silent. Games raise `level.gain` and move
 * `filter.frequency` per frame from their telemetry.
 */
export function createNoiseLoop(ctx, noiseBuffer, destination, { type, frequency, Q } = {}) {
  const source = ctx.createBufferSource()
  source.buffer = noiseBuffer
  source.loop = true
  const filter = ctx.createBiquadFilter()
  filter.type = type
  filter.frequency.value = frequency
  if (typeof Q === 'number') filter.Q.value = Q
  const level = ctx.createGain()
  level.gain.value = 0
  source.connect(filter)
  filter.connect(level)
  level.connect(destination)
  source.start()
  return { source, filter, level }
}

/**
 * A continuous tone layer: an oscillator into its own gain, which starts
 * silent. Games raise `level.gain` and move `osc.frequency` per frame.
 */
export function createOscillatorLoop(ctx, destination, { type, frequency } = {}) {
  const osc = ctx.createOscillator()
  osc.type = type
  osc.frequency.value = frequency
  const level = ctx.createGain()
  level.gain.value = 0
  osc.connect(level)
  level.connect(destination)
  osc.start()
  return { osc, level }
}

export class BaseAudioEngine {
  constructor(initialMuted = false) {
    this.ctx = null
    this.masterGain = null
    this.noiseBuffer = null
    this.muted = Boolean(initialMuted)
    this.unlocked = false
  }

  ensureContext() {
    if (typeof window === 'undefined') return null
    const AudioCtx = window.AudioContext || window.webkitAudioContext
    if (!AudioCtx) return null
    if (this.ctx) {
      // iOS Safari puts the context in 'interrupted' (a call, Siri, another
      // app) rather than 'suspended', so resume both.
      if (this.ctx.state === 'suspended' || this.ctx.state === 'interrupted') {
        this.ctx.resume?.()?.catch?.(() => {})
      }
      return this.ctx
    }

    this.ctx = new AudioCtx()
    this.masterGain = this.ctx.createGain()
    this.masterGain.gain.value = this.muted ? 0 : 0.45
    this.masterGain.connect(this.ctx.destination)

    this.noiseBuffer = createPinkNoiseBuffer(this.ctx, 2)
    this.initContinuousLoops(this.ctx, this.noiseBuffer, this.masterGain)
    this.unlocked = true
    return this.ctx
  }

  /** Override in game-specific audio engines */
  initContinuousLoops(ctx, noiseBuffer, masterGain) {}

  unlock() {
    this.ensureContext()
  }

  setMuted(nextMuted) {
    this.muted = Boolean(nextMuted)
    if (this.ctx && this.masterGain) {
      const now = this.ctx.currentTime
      this.masterGain.gain.cancelScheduledValues(now)
      this.masterGain.gain.linearRampToValueAtTime(this.muted ? 0 : 0.45, now + 0.04)
    }
  }

  playTone(freq, duration, delay = 0, type = 'triangle', peak = 0.25) {
    const c = this.ensureContext()
    if (!c || this.muted) return
    const t = c.currentTime + delay
    const osc = c.createOscillator()
    const g = c.createGain()
    osc.type = type
    osc.frequency.setValueAtTime(freq, t)
    g.gain.setValueAtTime(0.0001, t)
    g.gain.exponentialRampToValueAtTime(peak, t + 0.015)
    g.gain.exponentialRampToValueAtTime(0.0001, t + duration)
    osc.connect(g)
    g.connect(this.masterGain)
    osc.start(t)
    osc.stop(t + duration + 0.02)
  }

  createNoiseBurst(duration, decayTime = 0.04) {
    const c = this.ensureContext()
    if (!c) return null
    const sampleRate = c.sampleRate
    const len = Math.floor(sampleRate * duration)
    const buf = c.createBuffer(1, len, sampleRate)
    const ch = buf.getChannelData(0)
    for (let i = 0; i < len; i++) {
      ch[i] = (Math.random() * 2 - 1) * Math.exp(-i / (sampleRate * decayTime))
    }
    const src = c.createBufferSource()
    src.buffer = buf
    return src
  }

  /** Override in subclasses */
  updateContinuous(state) {}

  /** Override in subclasses */
  playSfx(event) {}
}
