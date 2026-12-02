import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["idle", "saving", "saved"]
  static values = { state: String }

  start(event) {
    if (event.target !== this.idleTarget.form) return

    this.stateValue = "saving"
  }

  stateValueChanged(state) {
    this.idleTarget.hidden = state !== "idle"
    this.savingTarget.hidden = state !== "saving"
    this.savedTarget.hidden = state !== "saved"

    clearTimeout(this.savedTimer)
    if (state === "saved") this.savedTimer = setTimeout(() => { this.stateValue = "idle" }, 1500)
  }

  disconnect() {
    clearTimeout(this.savedTimer)
  }
}
