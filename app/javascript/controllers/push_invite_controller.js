import { Controller } from "@hotwired/stimulus"

const STORAGE_KEY = "drivecash:push-invite"

export default class extends Controller {
  connect() {
    if (localStorage.getItem(STORAGE_KEY)) return
    if (!this.supportsPush()) return
    if (Notification.permission !== "default") return

    this.element.classList.remove("hidden")
  }

  dismiss() {
    localStorage.setItem(STORAGE_KEY, "dismissed")
    this.element.classList.add("hidden")
  }

  supportsPush() {
    return "serviceWorker" in navigator && "PushManager" in window && "Notification" in window
  }
}
