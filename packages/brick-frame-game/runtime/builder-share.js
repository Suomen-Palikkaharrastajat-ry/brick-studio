// Shared builder-share runtime wiring: clipboard paste for build links,
// BrickLink Studio `.io` archive download, and Escape closing the QR scanner.

/**
 * Wire builder share ports (`readClipboard`, `downloadStudioIo`) and the
 * capture-phase Escape listener for `#brick-qr-scanner-modal`.
 */
export function setupBuilderShare(
  ports,
  {
    defaultIoFilename = 'model.io',
    qrScanner,
    doc = globalThis.document,
    nav = globalThis.navigator,
    win = globalThis.window,
    urlApi = globalThis.URL,
  } = {},
) {
  ports?.readClipboard?.subscribe(async () => {
    if (!nav?.clipboard?.readText) {
      ports?.clipboardReadFailed?.send('unsupported')
      return
    }
    try {
      const text = await nav.clipboard.readText()
      ports?.clipboardRead?.send(String(text ?? ''))
    } catch (err) {
      ports?.clipboardReadFailed?.send(err?.name === 'NotAllowedError' ? 'denied' : 'failed')
    }
  })

  ports?.downloadStudioIo?.subscribe(async ({ filename, ldrText }) => {
    if (!doc?.createElement || !doc.body || !urlApi?.createObjectURL) return
    const { zipSync, strToU8 } = await import('fflate')
    const zipData = zipSync({ 'model.ldr': strToU8(String(ldrText ?? '')) })
    const blob = new Blob([zipData], { type: 'application/octet-stream' })
    const url = urlApi.createObjectURL(blob)
    const link = doc.createElement('a')
    link.href = url
    link.download = filename || defaultIoFilename
    doc.body.appendChild(link)
    link.click()
    link.remove()
    setTimeout(() => urlApi.revokeObjectURL?.(url), 0)
  })

  const onKeyDown = (event) => {
    if (event?.key !== 'Escape') return
    const scanner = doc?.getElementById?.('brick-qr-scanner-modal')
    if (scanner && scanner.style?.display !== 'none') {
      event.stopImmediatePropagation?.()
      event.preventDefault?.()
      qrScanner?.close?.()
    }
  }

  win?.addEventListener?.('keydown', onKeyDown, true)
  return onKeyDown
}
