// Once-per-session fullscreen prompt shown when an Xbox / standard gamepad is
// first detected on the page. Because browsers (especially macOS Safari) only
// allow `requestFullscreen()` inside a trusted user gesture, clicking the
// banner's button performs the fullscreen request cleanly.

export const FULLSCREEN_PROMPTED_KEY = 'palikkakehys.gamepadFullscreenPrompted'

export function createFullscreenPrompt({
  doc = typeof document !== 'undefined' ? document : undefined,
  win = typeof window !== 'undefined' ? window : undefined,
  storage = typeof sessionStorage !== 'undefined' ? sessionStorage : undefined,
  readLanguage = () => 'fi',
} = {}) {
  let memoryPrompted = false
  let banner = null

  function isFullscreen() {
    return Boolean(doc?.fullscreenElement || doc?.webkitFullscreenElement)
  }

  function isSupported() {
    return Boolean(
      doc?.fullscreenEnabled ||
        doc?.webkitFullscreenEnabled ||
        doc?.documentElement?.requestFullscreen ||
        doc?.documentElement?.webkitRequestFullscreen,
    )
  }

  function wasPrompted() {
    if (memoryPrompted) return true
    try {
      return storage?.getItem?.(FULLSCREEN_PROMPTED_KEY) === '1'
    } catch {
      return false
    }
  }

  function markPrompted() {
    memoryPrompted = true
    try {
      storage?.setItem?.(FULLSCREEN_PROMPTED_KEY, '1')
    } catch {}
  }

  function dismiss() {
    if (banner) {
      banner.remove?.()
      banner = null
    }
    doc?.removeEventListener?.('fullscreenchange', onFullscreenChange)
    doc?.removeEventListener?.('webkitfullscreenchange', onFullscreenChange)
    win?.removeEventListener?.('keydown', onKeyDown)
  }

  function onFullscreenChange() {
    if (isFullscreen()) {
      dismiss()
    }
  }

  function onKeyDown(evt) {
    if (evt?.key === 'Escape') {
      dismiss()
    }
  }

  function promptOnce() {
    if (wasPrompted() || isFullscreen() || !isSupported() || !doc?.body || !doc.createElement) {
      return false
    }
    markPrompted()
    dismiss()

    const isEn = String(readLanguage?.() || '').startsWith('en')
    const box = doc.createElement('div')
    box.setAttribute('role', 'region')
    box.setAttribute('data-testid', 'gamepad-fullscreen-prompt')
    box.setAttribute(
      'aria-label',
      isEn ? 'Xbox controller fullscreen prompt' : 'Xbox-ohjaimen koko näytön kehote',
    )
    box.style.cssText =
      'position:fixed;top:max(12px,env(safe-area-inset-top));left:50%;transform:translateX(-50%);' +
      'z-index:2147483000;max-width:calc(100vw - 24px);padding:10px 14px;border-radius:14px;' +
      'background:rgba(5,19,29,0.95);color:#ffffff;border:1px solid rgba(250,200,10,0.55);' +
      'font:600 13px/1.35 system-ui,sans-serif;display:flex;gap:10px;align-items:center;' +
      'box-shadow:0 8px 24px rgba(0,0,0,0.45)'

    const label = doc.createElement('span')
    label.textContent = isEn
      ? 'Xbox controller connected — switch to fullscreen?'
      : 'Xbox-ohjain yhdistetty — siirry koko näytön tilaan?'

    const acceptBtn = doc.createElement('button')
    acceptBtn.type = 'button'
    acceptBtn.setAttribute('data-testid', 'gamepad-fullscreen-accept')
    acceptBtn.textContent = isEn ? 'Fullscreen' : 'Koko näyttö'
    acceptBtn.style.cssText =
      'font:800 13px/1 system-ui,sans-serif;padding:8px 12px;border-radius:10px;border:0;' +
      'background:#fac80a;color:#05131d;cursor:pointer;white-space:nowrap'
    acceptBtn.addEventListener('click', () => {
      try {
        const root = doc.documentElement
        const req = root?.requestFullscreen?.() ?? root?.webkitRequestFullscreen?.()
        Promise.resolve(req).catch(() => {})
      } catch {}
      dismiss()
    })

    const closeBtn = doc.createElement('button')
    closeBtn.type = 'button'
    closeBtn.setAttribute('data-testid', 'gamepad-fullscreen-dismiss')
    closeBtn.setAttribute('aria-label', isEn ? 'Close' : 'Sulje')
    closeBtn.textContent = '×'
    closeBtn.style.cssText =
      'font:700 16px/1 system-ui,sans-serif;width:28px;height:28px;border-radius:999px;' +
      'border:1px solid rgba(255,255,255,0.2);background:rgba(255,255,255,0.08);color:#fff;' +
      'cursor:pointer;display:inline-flex;align-items:center;justify-content:center'
    closeBtn.addEventListener('click', dismiss)

    box.appendChild(label)
    box.appendChild(acceptBtn)
    box.appendChild(closeBtn)
    doc.body.appendChild(box)
    banner = box

    doc.addEventListener?.('fullscreenchange', onFullscreenChange)
    doc.addEventListener?.('webkitfullscreenchange', onFullscreenChange)
    win?.addEventListener?.('keydown', onKeyDown)
    return true
  }

  return { promptOnce, dismiss }
}
