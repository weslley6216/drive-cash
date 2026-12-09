import { Controller } from "@hotwired/stimulus"

const MAX_SIDE = 1280

export default class extends Controller {
  static targets = ["file", "form", "photo", "reading", "thumb", "choice", "field", "confirm"]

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

    return canvas.toDataURL("image/jpeg", 0.85)
  }
}
