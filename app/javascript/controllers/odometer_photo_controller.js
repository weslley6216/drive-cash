import { Controller } from "@hotwired/stimulus"

const MAX_SIDE = 1024
const JPEG_QUALITY = 0.8

export default class extends Controller {
  static targets = ["file", "form", "photo", "reading", "thumb", "choice", "field", "confirm"]
  static values = { timeout: Number }

  async read() {
    const file = this.fileTarget.files[0]
    if (!file) return

    const dataUrl = await this.resize(file).catch(() => "")

    this.photoTarget.value = dataUrl
    this.thumbTarget.src = dataUrl
    this.thumbTarget.hidden = !dataUrl
    this.readingTarget.classList.remove("hidden")
    this.choiceTargets.forEach((element) => element.classList.add("hidden"))
    this.fieldTarget.value = ""
    this.fieldTarget.classList.add("bg-slate-100", "animate-pulse")
    this.confirmTarget.disabled = true
    this.fileTarget.value = ""

    this.formTarget.requestSubmit()
  }

  watch(event) {
    clearTimeout(this.timer)
    const submission = event.detail.formSubmission
    if (!this.photoTarget.value) return

    this.timer = setTimeout(() => this.giveUp(submission), this.timeoutValue)
  }

  settle() {
    clearTimeout(this.timer)
  }

  giveUp(submission) {
    this.photoTarget.value = ""
    submission.stop()
    this.formTarget.requestSubmit()
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  focusField() {
    this.fieldTarget.focus()
    this.fieldTarget.select()
  }

  async resize(file) {
    const bitmap = await createImageBitmap(file)
    const scale = Math.min(1, MAX_SIDE / Math.max(bitmap.width, bitmap.height))
    const canvas = document.createElement("canvas")
    canvas.width = Math.round(bitmap.width * scale)
    canvas.height = Math.round(bitmap.height * scale)

    const context = canvas.getContext("2d")
    context.drawImage(bitmap, 0, 0, canvas.width, canvas.height)
    bitmap.close()

    return canvas.toDataURL("image/jpeg", JPEG_QUALITY)
  }
}
