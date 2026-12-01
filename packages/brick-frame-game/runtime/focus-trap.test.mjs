import { test } from 'node:test'
import assert from 'node:assert/strict'
import { initFocusTrap } from './focus-trap.js'

function fakeButton(name, modal) {
  return {
    name,
    disabled: false,
    focused: 0,
    style: {},
    hasAttribute: () => false,
    getAttribute: () => null,
    getClientRects: () => [{ width: 44, height: 44 }],
    focus() {
      this.focused += 1
      modal.doc.activeElement = this
    },
  }
}

test('Tab wraps from last to first and Shift+Tab wraps from first to last inside active modal', () => {
  let listener = null
  const doc = {
    activeElement: null,
    addEventListener: (type, fn, capture) => {
      if (type === 'keydown' && capture) listener = fn
    },
    querySelectorAll: () => [modal],
  }
  const modal = {
    doc,
    style: {},
    focused: 0,
    hasAttribute: () => false,
    getClientRects: () => [{ width: 300, height: 200 }],
    contains: (el) => el === modal || buttons.includes(el),
    querySelectorAll: () => buttons,
    focus() {
      this.focused += 1
      doc.activeElement = this
    },
  }
  const first = fakeButton('first', modal)
  const last = fakeButton('last', modal)
  const buttons = [first, last]

  initFocusTrap(doc, null)
  doc.activeElement = last
  let prevented = false
  listener({ key: 'Tab', shiftKey: false, preventDefault: () => { prevented = true } })
  assert.equal(prevented, true)
  assert.equal(doc.activeElement, first)

  prevented = false
  listener({ key: 'Tab', shiftKey: true, preventDefault: () => { prevented = true } })
  assert.equal(prevented, true)
  assert.equal(doc.activeElement, last)

  doc.activeElement = { external: true }
  prevented = false
  listener({ key: 'Tab', shiftKey: false, preventDefault: () => { prevented = true } })
  assert.equal(prevented, true)
  assert.equal(doc.activeElement, first)
})
