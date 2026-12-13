// Pure helpers for back-and-forth (ping-pong) label scrolling inside a clipped
// bar slot. Kept free of Quickshell imports so Qt Quick Test can exercise them
// directly.

function formatDisplayText(fullText, scrollEnabled, maxCharacters) {
  var value = String(fullText || "")
  if (scrollEnabled) return value
  var limit = Math.max(1, Number(maxCharacters) || 1)
  if (value.length <= limit) return value
  return value.slice(0, Math.max(1, limit - 1)).trim() + "…"
}

function overflowDistance(contentWidth, viewportWidth) {
  var content = Math.ceil(Number(contentWidth) || 0)
  var viewport = Math.floor(Number(viewportWidth) || 0)
  if (viewport <= 0 || content <= viewport) return 0
  return content - viewport
}

function slideDuration(distance, pixelsPerSecond, minDurationMs) {
  var dist = Math.max(0, Number(distance) || 0)
  if (dist <= 0) return 0
  var speed = Math.max(1, Number(pixelsPerSecond) || 32)
  var minMs = Math.max(0, Number(minDurationMs) || 1200)
  return Math.max(minMs, Math.round((dist / speed) * 1000))
}

function shouldScroll(state) {
  if (!state) return false
  return Boolean(
    state.enabled
    && (Number(state.overflow) || 0) > 0
    && state.isPlaying
    && state.labelVisible
    && state.widgetVisible
    && !state.vertical
    && !state.barHidden
    && !state.underFullscreen
    && !state.sessionLocked
    && !state.reduceMotion
  )
}
