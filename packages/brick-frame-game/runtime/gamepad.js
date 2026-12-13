// Shared Gamepad API runtime for Brick Frame games and builders (brick-play,
// brick-racer, brick-sails).
//
// Targets W3C standard-mapped controllers, especially Xbox Wireless Controllers
// on macOS Safari:
// - Safari keeps `navigator.getGamepads()` empty until the user presses a
//   button after page load, and `gamepadconnected` can fire late or be missed
//   if the controller was already paired. We combine `gamepadconnected` /
//   `gamepaddisconnected` with a lightweight 500 ms idle poll while visible,
//   switching to `requestAnimationFrame` only while at least one gamepad is
//   connected.
// - Filters out macOS phantom virtual/audio HID devices that appear in
//   `getGamepads()` with too few axes/buttons, and prioritizes `standard`
//   mapping ahead of non-standard devices.
// - Normalizes sticks with a radial deadzone (0.15) and analog triggers LT/RT
//   with a 0.08 deadzone, filters duplicate snapshots without getting stuck
//   near zero, unlocks Web Audio on the first button press, and neutralizes
//   held inputs on window blur, tab hide, or disconnect.

export const STICK_DEADZONE = 0.15
export const TRIGGER_DEADZONE = 0.08
export const MAX_SLOTS = 2
export const FLOAT_CHANGE_EPSILON = 0.01

const FLOAT_KEYS = ['leftX', 'leftY', 'rightX', 'rightY', 'lt', 'rt']
const BUTTON_KEYS = [
  'a',
  'b',
  'x',
  'y',
  'lb',
  'rb',
  'back',
  'start',
  'l3',
  'r3',
  'dpadUp',
  'dpadDown',
  'dpadLeft',
  'dpadRight',
]

function clamp(min, max, value) {
  return Math.max(min, Math.min(max, value))
}

function finiteOrZero(value) {
  return typeof value === 'number' && Number.isFinite(value) ? value : 0
}

/**
 * Apply a radial deadzone to a 2D analog stick and rescale remaining travel
 * smoothly to the unit circle.
 */
export function deadzoneStick(rawX, rawY, deadzone = STICK_DEADZONE) {
  const x = finiteOrZero(rawX)
  const y = finiteOrZero(rawY)
  const mag = Math.hypot(x, y)
  if (mag <= deadzone || deadzone >= 1) {
    return { x: 0, y: 0 }
  }
  const scaledMag = Math.min(1, (mag - deadzone) / (1 - deadzone))
  const factor = scaledMag / mag
  return {
    x: clamp(-1, 1, x * factor),
    y: clamp(-1, 1, y * factor),
  }
}

/**
 * Read an analog trigger (`buttons[6]` LT or `buttons[7]` RT) with deadzone
 * and digital-button fallback.
 */
export function readTrigger(btn, deadzone = TRIGGER_DEADZONE) {
  if (!btn) return 0
  let v = clamp(0, 1, finiteOrZero(btn.value))
  if (v === 0 && btn.pressed) {
    v = 1
  }
  if (v <= deadzone || deadzone >= 1) return 0
  return clamp(0, 1, (v - deadzone) / (1 - deadzone))
}

function readButton(btn) {
  if (!btn) return false
  return Boolean(btn.pressed || (typeof btn.value === 'number' && btn.value > 0.5))
}

function isUsableGamepad(pad) {
  if (!pad || !pad.connected) return false
  const buttons = pad.buttons?.length ?? 0
  const axes = pad.axes?.length ?? 0
  return buttons >= 4 || axes >= 2
}

/**
 * Filter out phantom/disconnected HID entries and select up to `maxSlots`
 * controllers, preferring `mapping === 'standard'` while preserving index order.
 */
export function selectGamepads(rawList, maxSlots = MAX_SLOTS) {
  if (!rawList) return []
  const usable = []
  for (let i = 0; i < rawList.length; i += 1) {
    const pad = rawList[i]
    if (isUsableGamepad(pad)) {
      usable.push({ pad, order: i })
    }
  }
  usable.sort((a, b) => {
    const aStd = a.pad.mapping === 'standard' ? 0 : 1
    const bStd = b.pad.mapping === 'standard' ? 0 : 1
    if (aStd !== bStd) return aStd - bStd
    const aIdx = typeof a.pad.index === 'number' ? a.pad.index : a.order
    const bIdx = typeof b.pad.index === 'number' ? b.pad.index : b.order
    return aIdx - bIdx
  })
  return usable.slice(0, maxSlots).map((entry) => entry.pad)
}

/**
 * Neutral controller snapshot matching `Game.Gamepad.State`.
 */
export function neutralState(slot = 0, connected = false) {
  return {
    slot,
    connected,
    leftX: 0,
    leftY: 0,
    rightX: 0,
    rightY: 0,
    lt: 0,
    rt: 0,
    a: false,
    b: false,
    x: false,
    y: false,
    lb: false,
    rb: false,
    back: false,
    start: false,
    l3: false,
    r3: false,
    dpadUp: false,
    dpadDown: false,
    dpadLeft: false,
    dpadRight: false,
  }
}

/**
 * Normalize a W3C standard-mapped gamepad (Xbox layout) into `Game.Gamepad.State`.
 */
export function readStandardGamepad(pad, slot = 0) {
  if (!pad || !pad.connected) {
    return neutralState(slot, false)
  }
  const axes = pad.axes || []
  const buttons = pad.buttons || []
  const left = deadzoneStick(axes[0], axes[1])
  const right = deadzoneStick(axes[2], axes[3])

  return {
    slot,
    connected: true,
    leftX: left.x,
    leftY: left.y,
    rightX: right.x,
    rightY: right.y,
    lt: readTrigger(buttons[6]),
    rt: readTrigger(buttons[7]),
    a: readButton(buttons[0]),
    b: readButton(buttons[1]),
    x: readButton(buttons[2]),
    y: readButton(buttons[3]),
    lb: readButton(buttons[4]),
    rb: readButton(buttons[5]),
    back: readButton(buttons[8]),
    start: readButton(buttons[9]),
    l3: readButton(buttons[10]),
    r3: readButton(buttons[11]),
    dpadUp: readButton(buttons[12]),
    dpadDown: readButton(buttons[13]),
    dpadLeft: readButton(buttons[14]),
    dpadRight: readButton(buttons[15]),
  }
}

/**
 * Determine whether `next` differs meaningfully from `prev`.
 * Transitions to or from exact `0` on any analog axis/trigger always report as
 * changed so controls never stick near zero under the deadband.
 */
export function stateChanged(prev, next) {
  if (!prev) return true
  if (prev.slot !== next.slot || prev.connected !== next.connected) return true
  for (const key of BUTTON_KEYS) {
    if (prev[key] !== next[key]) return true
  }
  for (const key of FLOAT_KEYS) {
    const a = prev[key]
    const b = next[key]
    if ((a === 0) !== (b === 0)) return true
    if (Math.abs(b - a) >= FLOAT_CHANGE_EPSILON) return true
  }
  return false
}

/**
 * Whether any button or trigger transitioned to pressed compared to `prev`.
 */
export function hasNewButtonPress(prev, next) {
  if (!next.connected) return false
  for (const key of BUTTON_KEYS) {
    if (next[key] && !(prev && prev[key])) return true
  }
  if (next.lt >= 0.35 && !(prev && prev.lt >= 0.35)) return true
  if (next.rt >= 0.35 && !(prev && prev.rt >= 0.35)) return true
  return false
}

/** Attribute the builders put on the card under the controller cursor
 * (`Game.BuilderPad.cursorAttribute`). */
export const CURSOR_ATTRIBUTE = 'data-gamepad-cursor'
export const CURSOR_MARGIN = 12

const SCROLLABLE_OVERFLOW = /(auto|scroll|overlay)/

/**
 * Scroll every scrollable ancestor of `el` (innermost first) just enough to
 * show it with `margin` px to spare, like `scrollIntoView({ block: 'nearest',
 * inline: 'nearest' })` but without ever scrolling the page itself, so a
 * drawer card never drags the 3D canvas along.
 */
export function scrollCursorIntoView(el, win, margin = CURSOR_MARGIN) {
  if (!el || typeof el.getBoundingClientRect !== 'function') return
  const doc = el.ownerDocument
  let node = el.parentElement
  while (node && node !== doc?.body && node !== doc?.documentElement) {
    const style = win?.getComputedStyle?.(node)
    const canY =
      Boolean(style && SCROLLABLE_OVERFLOW.test(style.overflowY)) && node.scrollHeight > node.clientHeight
    const canX =
      Boolean(style && SCROLLABLE_OVERFLOW.test(style.overflowX)) && node.scrollWidth > node.clientWidth
    if (canY || canX) {
      const box = node.getBoundingClientRect()
      const rect = el.getBoundingClientRect()
      if (canY) {
        const top = box.top + (node.clientTop || 0)
        const bottom = top + node.clientHeight
        if (rect.top < top + margin) {
          node.scrollTop += rect.top - top - margin
        } else if (rect.bottom > bottom - margin) {
          node.scrollTop += Math.min(rect.bottom - bottom + margin, rect.top - top - margin)
        }
      }
      if (canX) {
        const left = box.left + (node.clientLeft || 0)
        const right = left + node.clientWidth
        if (rect.left < left + margin) {
          node.scrollLeft += rect.left - left - margin
        } else if (rect.right > right - margin) {
          node.scrollLeft += Math.min(rect.right - right + margin, rect.left - left - margin)
        }
      }
    }
    node = node.parentElement
  }
}

/**
 * Watch the DOM for the controller cursor (`[data-gamepad-cursor]`) and scroll
 * it into view whenever it lands on another card, so moving through a long
 * part catalog or build list never leaves the highlight off-screen.
 */
export function watchGamepadCursor(options = {}) {
  const win = options.win ?? (typeof window !== 'undefined' ? window : undefined)
  const doc = options.doc ?? (typeof document !== 'undefined' ? document : undefined)
  const Observer = win?.MutationObserver
  const root = doc?.body
  if (typeof Observer !== 'function' || !root || typeof doc.querySelector !== 'function') {
    return { stop() {}, check() {} }
  }
  const schedule =
    typeof win.requestAnimationFrame === 'function' ? (cb) => win.requestAnimationFrame(cb) : (cb) => setTimeout(cb, 0)
  let last = null
  let scheduled = false
  let stopped = false

  function check() {
    scheduled = false
    if (stopped) return
    const el = doc.querySelector(`[${CURSOR_ATTRIBUTE}]`)
    if (el && el !== last) {
      try {
        scrollCursorIntoView(el, win)
      } catch {}
    }
    last = el
  }

  const observer = new Observer(() => {
    if (!scheduled) {
      scheduled = true
      schedule(check)
    }
  })
  observer.observe(root, {
    subtree: true,
    childList: true,
    attributes: true,
    attributeFilter: [CURSOR_ATTRIBUTE],
  })
  check()

  return {
    check,
    stop() {
      stopped = true
      observer.disconnect()
    },
  }
}

/**
 * Start gamepad polling and lifecycle listeners wired to `ports.gamepadState`.
 * Once a controller connects it also starts `watchGamepadCursor` (disable with
 * `keepCursorVisible: false`).
 */
export function setupGamepad(ports, options = {}) {
  const win = options.win ?? (typeof window !== 'undefined' ? window : undefined)
  const nav = options.nav ?? (typeof navigator !== 'undefined' ? navigator : undefined)
  const doc = options.doc ?? (typeof document !== 'undefined' ? document : undefined)
  const audioEngine = options.audioEngine
  const onFirstConnect = options.onFirstConnect
  const maxSlots = options.maxSlots ?? MAX_SLOTS
  const idlePollMs = options.idlePollMs ?? 500
  const requestFrame =
    options.requestFrame ??
    (typeof win?.requestAnimationFrame === 'function' ? (cb) => win.requestAnimationFrame(cb) : null)
  const cancelFrame =
    options.cancelFrame ??
    (typeof win?.cancelAnimationFrame === 'function' ? (id) => win.cancelAnimationFrame(id) : null)

  if (!nav || typeof nav.getGamepads !== 'function') {
    return { stop() {}, poll() {} }
  }

  const keepCursorVisible = options.keepCursorVisible ?? true
  const lastSent = new Array(maxSlots).fill(null)
  let cursorWatcher = null
  let stopped = false
  let firstConnectFired = false
  let rafId = null
  let idleTimer = null

  function isHidden() {
    return doc?.visibilityState === 'hidden'
  }

  function cancelRaf() {
    if (rafId !== null) {
      cancelFrame?.(rafId)
      rafId = null
    }
  }

  function stopIdle() {
    if (idleTimer !== null) {
      clearInterval(idleTimer)
      idleTimer = null
    }
  }

  function startIdle() {
    if (stopped || idleTimer !== null || idlePollMs <= 0 || isHidden()) return
    idleTimer = setInterval(() => {
      poll()
    }, idlePollMs)
  }

  function scheduleRaf() {
    if (stopped || rafId !== null || !requestFrame || isHidden()) return
    rafId = requestFrame(() => {
      rafId = null
      poll()
    })
  }

  function sendSnapshot(slot, next) {
    lastSent[slot] = next
    try {
      ports?.gamepadState?.send(next)
    } catch (err) {
      console.warn('[gamepad] gamepadState send failed', err)
    }
  }

  function neutralizeConnected() {
    for (let slot = 0; slot < maxSlots; slot += 1) {
      const prev = lastSent[slot]
      if (prev && prev.connected) {
        const next = neutralState(slot, true)
        if (stateChanged(prev, next)) {
          sendSnapshot(slot, next)
        }
      }
    }
  }

  function poll() {
    if (stopped || isHidden()) return
    let rawPads
    try {
      rawPads = nav.getGamepads()
    } catch {
      return
    }
    const selected = selectGamepads(rawPads, maxSlots)

    if (selected.length > 0 && !firstConnectFired) {
      firstConnectFired = true
      if (keepCursorVisible && !cursorWatcher) {
        cursorWatcher = watchGamepadCursor({ win, doc })
      }
      try {
        onFirstConnect?.(selected)
      } catch {}
    }

    for (let slot = 0; slot < maxSlots; slot += 1) {
      const pad = selected[slot]
      const prev = lastSent[slot]
      if (pad) {
        const next = readStandardGamepad(pad, slot)
        if (stateChanged(prev, next)) {
          if (hasNewButtonPress(prev, next)) {
            try {
              audioEngine?.unlock?.()
            } catch {}
          }
          sendSnapshot(slot, next)
        }
      } else if (prev && prev.connected) {
        sendSnapshot(slot, neutralState(slot, false))
      }
    }

    if (selected.length > 0) {
      stopIdle()
      scheduleRaf()
    } else {
      cancelRaf()
      startIdle()
    }
  }

  const onConnect = () => poll()
  const onDisconnect = () => poll()
  const onBlur = () => {
    cancelRaf()
    neutralizeConnected()
  }
  const onFocus = () => poll()
  const onVisibilityChange = () => {
    if (isHidden()) {
      cancelRaf()
      stopIdle()
      neutralizeConnected()
    } else {
      poll()
    }
  }

  win?.addEventListener?.('gamepadconnected', onConnect)
  win?.addEventListener?.('gamepaddisconnected', onDisconnect)
  win?.addEventListener?.('blur', onBlur)
  win?.addEventListener?.('focus', onFocus)
  doc?.addEventListener?.('visibilitychange', onVisibilityChange)

  poll()

  function stop() {
    stopped = true
    cancelRaf()
    stopIdle()
    cursorWatcher?.stop()
    cursorWatcher = null
    win?.removeEventListener?.('gamepadconnected', onConnect)
    win?.removeEventListener?.('gamepaddisconnected', onDisconnect)
    win?.removeEventListener?.('blur', onBlur)
    win?.removeEventListener?.('focus', onFocus)
    doc?.removeEventListener?.('visibilitychange', onVisibilityChange)
  }

  return { stop, poll }
}
