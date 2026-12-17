// A small notice at the top of the page, outside the Elm app (which may be
// the part that is in trouble): for the safe-mode start after a crash
// (`crash-guard.js`) and for lost graphics (`webgl-recovery.js`). One notice
// at a time; a new message replaces the old one. Without a document (tests,
// a broken page) it does nothing.

/** How long (ms) a notice without a button stays up. */
export const NOTICE_MS = 6000

/** Font size of a notice: 14px on a phone, growing with the viewport (the
 * notice is fixed to the page, so it measures `vmin`, not a game container)
 * to about 19px on a 1080p desktop, at most 20px. Padding, gap, corners and
 * the button are in `em`, so they scale with it. */
export const NOTICE_FONT_SIZE = 'clamp(14px, 0.45rem + 1.1vmin, 20px)'

export function createNotice(doc = globalThis.document, timers = globalThis) {
  let box = null
  let timer = null

  const clear = () => {
    if (timer !== null) timers.clearTimeout?.(timer)
    timer = null
    box?.remove?.()
    box = null
  }

  return {
    /** Show `message`; with `action` ({ label, onClick }) it stays until clicked. */
    show(message, action = null) {
      try {
        if (!doc?.body || !doc.createElement) return
        clear()
        box = doc.createElement('div')
        box.setAttribute('role', 'status')
        box.setAttribute('data-testid', 'page-notice')
        box.style.cssText =
          'position:fixed;top:max(12px,env(safe-area-inset-top));left:50%;transform:translateX(-50%);' +
          'z-index:2147483000;max-width:calc(100vw - 32px);padding:0.7em 1em;border-radius:0.85em;' +
          'background:rgba(5,19,29,0.92);color:#fff;font:600 14px/1.35 system-ui,sans-serif;' +
          `font-size:${NOTICE_FONT_SIZE};` +
          'display:flex;gap:0.85em;align-items:center;box-shadow:0 0.3em 1.15em rgba(0,0,0,0.4)'
        const text = doc.createElement('span')
        text.textContent = String(message)
        box.appendChild(text)
        if (action) {
          const button = doc.createElement('button')
          button.type = 'button'
          button.textContent = String(action.label)
          button.style.cssText =
            'font:inherit;padding:0.45em 0.85em;border-radius:0.6em;border:0;background:#fac80a;color:#05131d;cursor:pointer'
          button.addEventListener('click', () => action.onClick?.())
          box.appendChild(button)
        } else {
          timer = timers.setTimeout?.(clear, NOTICE_MS) ?? null
        }
        doc.body.appendChild(box)
      } catch {
        // A notice is never worth breaking the page for.
      }
    },
    clear,
  }
}
