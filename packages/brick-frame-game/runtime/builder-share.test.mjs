import { test } from 'node:test'
import assert from 'node:assert/strict'
import { setupBuilderShare } from './builder-share.js'

function port() {
  const listeners = []
  return {
    subscribe: (f) => listeners.push(f),
    send: (v) => listeners.forEach((f) => f(v)),
    sent: () => listeners,
  }
}

test('readClipboard forwards text and classifies unsupported/denied/failed errors', async () => {
  const sent = []
  const mkPorts = () => ({
    readClipboard: port(),
    clipboardRead: { send: (v) => sent.push(['ok', v]) },
    clipboardReadFailed: { send: (v) => sent.push(['err', v]) },
  })

  const p1 = mkPorts()
  setupBuilderShare(p1, { nav: {}, doc: {}, win: {} })
  await p1.readClipboard.sent()[0]()

  const p2 = mkPorts()
  setupBuilderShare(p2, {
    nav: { clipboard: { readText: async () => 'https://ohoi.palikkaharrastajat.fi/#b/abc' } },
    doc: {},
    win: {},
  })
  await p2.readClipboard.sent()[0]()

  const p3 = mkPorts()
  setupBuilderShare(p3, {
    nav: { clipboard: { readText: async () => { const e = new Error('no'); e.name = 'NotAllowedError'; throw e } } },
    doc: {},
    win: {},
  })
  await p3.readClipboard.sent()[0]()

  assert.deepEqual(sent, [
    ['err', 'unsupported'],
    ['ok', 'https://ohoi.palikkaharrastajat.fi/#b/abc'],
    ['err', 'denied'],
  ])
})

test('Escape closes a visible QR scanner modal before underlying dialogs', () => {
  let closed = 0
  let stopped = false
  let prevented = false
  let handler = null
  const scanner = { style: { display: 'flex' } }
  setupBuilderShare(
    {},
    {
      qrScanner: { close: () => { closed += 1 } },
      doc: { getElementById: (id) => (id === 'brick-qr-scanner-modal' ? scanner : null) },
      win: { addEventListener: (t, fn, cap) => { if (t === 'keydown' && cap) handler = fn } },
    },
  )
  handler({
    key: 'Escape',
    stopImmediatePropagation: () => { stopped = true },
    preventDefault: () => { prevented = true },
  })
  assert.equal(closed, 1)
  assert.equal(stopped, true)
  assert.equal(prevented, true)
})
