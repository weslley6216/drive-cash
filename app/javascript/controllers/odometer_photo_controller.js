import { Controller } from "@hotwired/stimulus"

const MAX_SIDE = 1024
const JPEG_QUALITY = 0.8

export default class extends Controller {
  static targets = ["file", "form", "photo", "attempt", "reading", "thumb", "choice", "field", "confirm"]
  static values = { timeout: Number, eventsUrl: String }

  async read() {
    const file = this.fileTarget.files[0]
    if (!file) return

    this.attemptTarget.value = Date.now().toString(36)
    this.pickedAt = performance.now()
    this.report("picked", `type=${file.type || "none"} bytes=${file.size}`)

    const dataUrl = await this.resize(file).catch((error) => {
      this.report("resize_failed", error?.name || "unknown")
      return ""
    })
    if (dataUrl) this.report("resized", `chars=${dataUrl.length}`)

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
    this.waiting = true
    const submission = event.detail.formSubmission
    this.report("sent", `with_photo=${Boolean(this.photoTarget.value)}`)
    if (!this.photoTarget.value) return

    this.timer = setTimeout(() => this.giveUp(submission), this.timeoutValue)
  }

  responded(event) {
    this.report("response", `status=${event.detail.fetchResponse?.statusCode}`)
  }

  failed(event) {
    this.report("network_error", event.detail.error?.message || "unknown")
  }

  settle(event) {
    clearTimeout(this.timer)
    this.waiting = false
    this.report("submit_end", `success=${event.detail.success}`)
  }

  rendered(event) {
    if (event.target.id !== "odometer_reading") return

    this.report("rendered", "")
  }

  visibility() {
    if (!this.waiting) return

    this.report("visibility", document.visibilityState)
  }

  giveUp(submission) {
    this.report("timeout", `after_ms=${this.timeoutValue}`)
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

  report(stage, detail) {
    const body = new FormData()
    body.append("authenticity_token", document.querySelector('meta[name="csrf-token"]')?.content || "")
    body.append("attempt", this.attemptTarget.value)
    body.append("stage", stage)
    body.append("detail", `${detail} t=${Math.round(performance.now() - (this.pickedAt || 0))}ms`)
    navigator.sendBeacon(this.eventsUrlValue, body)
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
