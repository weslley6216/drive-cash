import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { count: Number, clearTray: Boolean }

  connect() {
    this.syncBadge()
    if (this.clearTrayValue) this.clearTray()
  }

  syncBadge() {
    if (!navigator.setAppBadge) return

    if (this.countValue > 0) {
      navigator.setAppBadge(this.countValue)
    } else if (navigator.clearAppBadge) {
      navigator.clearAppBadge()
    }
  }

  clearTray() {
    if (!("serviceWorker" in navigator)) return

    navigator.serviceWorker.ready
      .then((registration) => registration.getNotifications())
      .then((notifications) => notifications.forEach((notification) => notification.close()))
  }
}
