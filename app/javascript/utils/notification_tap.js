const TAP_CACHE = 'notification-tap'
const TAP_KEY = '/notification-tap'
const MAX_AGE_MS = 60_000

async function takeTap() {
  const cache = await caches.open(TAP_CACHE)
  const storedTap = await cache.match(TAP_KEY)
  if (!storedTap) return null

  const tap = await storedTap.json()
  const taken = await cache.delete(TAP_KEY)
  return taken ? tap : null
}

async function followTap(trigger) {
  const tap = await takeTap()
  if (!tap) return

  const age = Date.now() - tap.at
  if (age > MAX_AGE_MS) return

  const url = new URL(tap.url, window.location.origin)
  url.searchParams.set('tap', trigger)
  url.searchParams.set('tap_age_ms', age)
  window.location.assign(url)
}

export function followNotificationTaps() {
  navigator.serviceWorker.addEventListener('message', (event) => {
    if (event.data?.type === 'notification-tap') followTap('message')
  })
  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState === 'visible') followTap('visible')
  })
  followTap('launch')
}
