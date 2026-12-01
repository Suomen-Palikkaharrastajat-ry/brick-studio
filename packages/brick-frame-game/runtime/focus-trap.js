// Modal keyboard focus trap: keeps Tab / Shift+Tab inside the topmost
// visible modal (`[role="dialog"][aria-modal="true"]` or
// `[role="alertdialog"][aria-modal="true"]`).

const MODAL_SELECTOR = '[role="dialog"][aria-modal="true"], [role="alertdialog"][aria-modal="true"]'
const FOCUSABLE_SELECTOR =
  'a[href], button:not([disabled]), textarea:not([disabled]), input:not([disabled]):not([type="hidden"]), select:not([disabled]), [tabindex]:not([tabindex="-1"])'

function isVisible(el, win) {
  if (!el || el.style?.display === 'none') return false
  if (el.hasAttribute?.('hidden')) return false
  if (typeof el.getClientRects === 'function' && el.getClientRects().length === 0) return false
  const computed = win?.getComputedStyle?.(el)
  if (computed && (computed.display === 'none' || computed.visibility === 'hidden')) return false
  return true
}

/** Return the topmost visible modal element in `doc`, or null. */
export function activeModal(doc = globalThis.document, win = globalThis.window) {
  const nodes = Array.from(doc?.querySelectorAll?.(MODAL_SELECTOR) ?? []).filter((el) => isVisible(el, win))
  return nodes.length > 0 ? nodes[nodes.length - 1] : null
}

/** Return visible focusable descendants inside `modal`. */
export function focusableIn(modal, win = globalThis.window) {
  return Array.from(modal?.querySelectorAll?.(FOCUSABLE_SELECTOR) ?? []).filter(
    (el) => !el.disabled && el.getAttribute?.('aria-hidden') !== 'true' && isVisible(el, win),
  )
}

/** Install a capture-phase Tab focus trap on `doc`. Returns the listener. */
export function initFocusTrap(doc = globalThis.document, win = globalThis.window) {
  if (!doc?.addEventListener) return null
  const onKeyDown = (event) => {
    if (event?.key !== 'Tab') return
    const modal = activeModal(doc, win)
    if (!modal) return
    const items = focusableIn(modal, win)
    if (items.length === 0) {
      event.preventDefault?.()
      modal.focus?.()
      return
    }
    const first = items[0]
    const last = items[items.length - 1]
    const current = doc.activeElement
    if (!modal.contains?.(current)) {
      event.preventDefault?.()
      ;(event.shiftKey ? last : first).focus?.()
      return
    }
    if (event.shiftKey && current === first) {
      event.preventDefault?.()
      last.focus?.()
    } else if (!event.shiftKey && current === last) {
      event.preventDefault?.()
      first.focus?.()
    }
  }
  doc.addEventListener('keydown', onKeyDown, true)
  return onKeyDown
}
