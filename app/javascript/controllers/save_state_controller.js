import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["idle", "saving", "saved"]
  static values = { state: String }

  start(event) {
    if (event.target !== this.idleTarget.form) return

    this.stateValue = "saving"
  }

  finish(event) {
    if (event.target !== this.idleTarget.form || event.detail.success) return

    this.stateValue = "idle"
  }

  refresh() {
    this.idleTarget.disabled = !this.dirty
  }

  get dirty() {
    return Array.from(this.idleTarget.form.elements).some((element) => (
      "savedValue" in element.dataset && element.value !== element.dataset.savedValue
    ))
  }

  stateValueChanged(state) {
    this.idleTarget.hidden = state !== "idle"
    this.savingTarget.hidden = state !== "saving"
    this.savedTarget.hidden = state !== "saved"
    this.refresh()

    clearTimeout(this.savedTimer)
    if (state === "saved") this.savedTimer = setTimeout(() => { this.stateValue = "idle" }, 1500)
  }

  disconnect() {
    clearTimeout(this.savedTimer)
  }
}
