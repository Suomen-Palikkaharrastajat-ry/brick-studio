/**
 * Shared fullscreen toggle helper supporting both the standard Fullscreen API
 * and macOS Safari / WebKit prefixed fullscreen methods and events.
 */

export function isFullscreen(doc = typeof document !== 'undefined' ? document : undefined) {
  return Boolean(doc?.fullscreenElement || doc?.webkitFullscreenElement)
}

export function isFullscreenSupported(doc = typeof document !== 'undefined' ? document : undefined) {
  return Boolean(
    doc?.fullscreenEnabled ||
      doc?.webkitFullscreenEnabled ||
      doc?.documentElement?.requestFullscreen ||
      doc?.documentElement?.webkitRequestFullscreen,
  )
}

export function toggleFullscreen(doc = typeof document !== 'undefined' ? document : undefined) {
  if (!doc) return false
  if (isFullscreen(doc)) {
    try {
      const req = doc.exitFullscreen?.() ?? doc.webkitExitFullscreen?.()
      Promise.resolve(req).catch(() => {})
      return true
    } catch {
      return false
    }
  }
  const root = doc.documentElement
  if (!root) return false
  try {
    const req = root.requestFullscreen?.() ?? root.webkitRequestFullscreen?.()
    Promise.resolve(req).catch(() => {})
    return Boolean(req !== undefined || root.requestFullscreen || root.webkitRequestFullscreen)
  } catch {
    return false
  }
}

export function setupFullscreen(
  ports,
  { doc = typeof document !== 'undefined' ? document : undefined } = {},
) {
  if (!doc) {
    return () => {}
  }

  const notify = () => {
    ports?.fullscreenChanged?.send?.(isFullscreen(doc))
  }

  ports?.toggleFullscreen?.subscribe?.(() => {
    toggleFullscreen(doc)
  })

  doc.addEventListener?.('fullscreenchange', notify)
  doc.addEventListener?.('webkitfullscreenchange', notify)
  notify()

  return () => {
    doc.removeEventListener?.('fullscreenchange', notify)
    doc.removeEventListener?.('webkitfullscreenchange', notify)
  }
}
