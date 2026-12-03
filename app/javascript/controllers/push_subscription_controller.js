import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { vapidKey: String, url: String }
  static targets = ["toggle", "blocked", "unsupported", "iosInstall"]

  connect() {
    if (this.isIosOutsideHomeScreen()) {
      this.showHint("iosInstall")
      return
    }

    if (!this.supportsPush()) {
      this.showHint("unsupported")
      return
    }

    if (Notification.permission === "denied") {
      this.showHint("blocked")
      return
    }

    this.syncToggle()
  }

  async toggle() {
    if (this.toggleTarget.checked) {
      await this.enable()
    } else {
      await this.unsubscribe()
    }
  }

  async enable() {
    const permission = await Notification.requestPermission()
    if (permission !== "granted") {
      this.showHint("blocked")
      return
    }

    const registration = await navigator.serviceWorker.ready
    const subscription = await registration.pushManager.subscribe({
      userVisibleOnly:      true,
      applicationServerKey: this.urlSafeKey(this.vapidKeyValue)
    })

    await fetch(this.urlValue, {
      method:  "POST",
      headers: { "Content-Type": "application/json", "X-CSRF-Token": this.csrfToken() },
      body:    JSON.stringify({ subscription: subscription.toJSON() })
    })

    if (this.hasToggleTarget) this.toggleTarget.checked = true
  }

  async unsubscribe() {
    const registration = await navigator.serviceWorker.ready
    const subscription = await registration.pushManager.getSubscription()
    if (!subscription) return

    await subscription.unsubscribe()
    await fetch(this.urlValue, {
      method:  "DELETE",
      headers: { "Content-Type": "application/json", "X-CSRF-Token": this.csrfToken() },
      body:    JSON.stringify({ endpoint: subscription.endpoint })
    })
  }

  async syncToggle() {
    if (!this.hasToggleTarget) return

    const registration = await navigator.serviceWorker.ready
    const subscription = await registration.pushManager.getSubscription()
    this.toggleTarget.checked = !!subscription
  }

  isIosOutsideHomeScreen() {
    const isIos = /iPhone|iPad/.test(navigator.userAgent)
    const standalone = navigator.standalone || window.matchMedia("(display-mode: standalone)").matches
    return isIos && !standalone
  }

  supportsPush() {
    return "serviceWorker" in navigator && "PushManager" in window && "Notification" in window
  }

  showHint(name) {
    if (this.hasToggleTarget) this.toggleTarget.disabled = true
    if (name === "blocked" && this.hasBlockedTarget) this.blockedTarget.classList.remove("hidden")
    if (name === "unsupported" && this.hasUnsupportedTarget) this.unsupportedTarget.classList.remove("hidden")
    if (name === "iosInstall" && this.hasIosInstallTarget) this.iosInstallTarget.classList.remove("hidden")
  }

  urlSafeKey(base64Key) {
    const padding = "=".repeat((4 - (base64Key.length % 4)) % 4)
    const base64 = (base64Key + padding).replace(/-/g, "+").replace(/_/g, "/")
    const rawData = window.atob(base64)
    return Uint8Array.from([...rawData].map((char) => char.charCodeAt(0)))
  }

  csrfToken() {
    return document.querySelector('meta[name="csrf-token"]')?.content
  }
}
