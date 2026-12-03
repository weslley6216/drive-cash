import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "removal", "saved", "initial", "preview", "remove", "newCaption", "removedCaption", "error", "errorText"]
  static values = { removeLabel: String, discardLabel: String, invalidType: String }

  preview({ detail: { file } }) {
    this.pendingFile = file
    this.putFileInInput(file)
    this.removalTarget.value = ""

    if (this.objectUrl) URL.revokeObjectURL(this.objectUrl)
    this.objectUrl = URL.createObjectURL(file)
    this.previewTarget.src = this.objectUrl

    this.savedTarget.hidden = true
    if (this.hasInitialTarget) this.initialTarget.hidden = true
    this.errorTarget.hidden = true
    this.removedCaptionTarget.hidden = true
    this.previewTarget.hidden = false
    this.newCaptionTarget.hidden = false

    this.removeTarget.hidden = false
    this.removeTarget.setAttribute("aria-label", this.discardLabelValue)
    this.element.classList.add("pb-6")

    this.notifyChange(this.inputTarget)
  }

  dismiss() {
    if (this.pendingFile) {
      this.pendingFile = null
      this.clearInput()
      this.removalTarget.value = ""
      this.hidePreview()
      this.savedTarget.hidden = false
      this.resetRemoveButton()
      this.element.classList.remove("pb-6")
      this.notifyChange(this.inputTarget)
    } else {
      this.removalTarget.value = "1"
      this.savedTarget.hidden = true
      this.removeTarget.hidden = true
      if (this.hasInitialTarget) this.initialTarget.hidden = false
      this.removedCaptionTarget.hidden = false
      this.element.classList.add("pb-6")
      this.notifyChange(this.removalTarget)
    }
  }

  reject() {
    this.pendingFile = null
    this.clearInput()
    this.removalTarget.value = ""
    this.hidePreview()
    this.removedCaptionTarget.hidden = true
    this.savedTarget.hidden = false
    if (this.hasInitialTarget) this.initialTarget.hidden = true
    this.resetRemoveButton()

    this.errorTextTarget.textContent = this.invalidTypeValue
    this.errorTarget.hidden = false
    this.element.classList.add("pb-6")

    this.notifyChange(this.inputTarget)
  }

  restore() {
    if (this.pendingFile) {
      this.putFileInInput(this.pendingFile)
    } else {
      this.clearInput()
    }

    this.notifyChange(this.inputTarget)
  }

  disconnect() {
    if (this.objectUrl) URL.revokeObjectURL(this.objectUrl)
  }

  putFileInInput(file) {
    const transfer = new DataTransfer()
    transfer.items.add(file)
    this.inputTarget.files = transfer.files
  }

  clearInput() {
    this.inputTarget.value = ""
  }

  hidePreview() {
    this.previewTarget.hidden = true
    this.newCaptionTarget.hidden = true
  }

  resetRemoveButton() {
    if (this.hasInitialTarget) {
      this.removeTarget.hidden = false
      this.removeTarget.setAttribute("aria-label", this.removeLabelValue)
    } else {
      this.removeTarget.hidden = true
    }
  }

  notifyChange(target) {
    target.dispatchEvent(new Event("input", { bubbles: true }))
  }
}
