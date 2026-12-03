import { Controller } from "@hotwired/stimulus"

const SIDE = 256

export default class extends Controller {
  static targets = ["input", "overlay", "area", "image", "mask", "zoom", "use", "useLabel", "uploadingLabel"]

  connect() {
    this.offsetX = 0
    this.offsetY = 0
    this.pointers = new Map()
  }

  async open(event) {
    const input = event.target
    const file = input.files[0]
    if (!file) return

    const bitmap = await createImageBitmap(file).catch(() => null)
    if (!bitmap) {
      input.form.requestSubmit()
      return
    }

    this.bitmap = bitmap
    this.offsetX = 0
    this.offsetY = 0
    this.zoomTarget.value = 0

    if (this.objectUrl) URL.revokeObjectURL(this.objectUrl)
    this.objectUrl = URL.createObjectURL(file)
    this.imageTarget.src = this.objectUrl

    this.overlayTarget.classList.remove("hidden")
    this.overlayTarget.classList.add("flex")

    this.layout()
  }

  layout() {
    const hole = this.maskTarget.offsetWidth
    this.base = hole / Math.min(this.bitmap.width, this.bitmap.height)
    this.imageTarget.style.width = `${this.bitmap.width * this.base}px`
    this.imageTarget.style.height = `${this.bitmap.height * this.base}px`
    this.clampOffset()
    this.render()
  }

  zoomFactor() {
    return 1 + (3 * Number(this.zoomTarget.value)) / 100
  }

  clampOffset() {
    const hole = this.maskTarget.offsetWidth
    const scale = this.zoomFactor()
    const width = this.bitmap.width * this.base * scale
    const height = this.bitmap.height * this.base * scale
    const maxX = Math.max(0, (width - hole) / 2)
    const maxY = Math.max(0, (height - hole) / 2)
    this.offsetX = Math.min(maxX, Math.max(-maxX, this.offsetX))
    this.offsetY = Math.min(maxY, Math.max(-maxY, this.offsetY))
  }

  render() {
    this.imageTarget.style.transform = `translate(calc(-50% + ${this.offsetX}px), calc(-50% + ${this.offsetY}px)) scale(${this.zoomFactor()})`
  }

  zoom() {
    this.clampOffset()
    this.render()
  }

  zoomIn() {
    this.zoomTarget.value = Math.min(100, Number(this.zoomTarget.value) + 10)
    this.zoom()
  }

  zoomOut() {
    this.zoomTarget.value = Math.max(0, Number(this.zoomTarget.value) - 10)
    this.zoom()
  }

  grab(event) {
    try {
      this.areaTarget.setPointerCapture(event.pointerId)
    } catch { }
    this.pointers.set(event.pointerId, { x: event.clientX, y: event.clientY })

    if (this.pointers.size === 1) {
      this.dragStart = { x: event.clientX, y: event.clientY, offsetX: this.offsetX, offsetY: this.offsetY }
    } else if (this.pointers.size === 2) {
      this.pinchStartDistance = this.pointerDistance()
      this.pinchStartZoom = Number(this.zoomTarget.value)
    }
  }

  drag(event) {
    if (!this.pointers.has(event.pointerId)) return
    this.pointers.set(event.pointerId, { x: event.clientX, y: event.clientY })

    if (this.pointers.size === 2) {
      const ratio = this.pointerDistance() / this.pinchStartDistance
      this.zoomTarget.value = Math.min(100, Math.max(0, Math.round(this.pinchStartZoom + (ratio - 1) * 100)))
      this.zoom()
    } else if (this.pointers.size === 1 && this.dragStart) {
      this.offsetX = this.dragStart.offsetX + (event.clientX - this.dragStart.x)
      this.offsetY = this.dragStart.offsetY + (event.clientY - this.dragStart.y)
      this.clampOffset()
      this.render()
    }
  }

  release(event) {
    this.pointers.delete(event.pointerId)
    if (this.pointers.size < 2) this.pinchStartDistance = null
    if (this.pointers.size === 1) {
      const [remaining] = this.pointers.values()
      this.dragStart = { x: remaining.x, y: remaining.y, offsetX: this.offsetX, offsetY: this.offsetY }
    }
    if (this.pointers.size === 0) this.dragStart = null
  }

  pointerDistance() {
    const [a, b] = [...this.pointers.values()]
    return Math.hypot(a.x - b.x, a.y - b.y)
  }

  cancel() {
    this.overlayTarget.classList.add("hidden")
    this.overlayTarget.classList.remove("flex")
    this.inputTarget.value = ""
    if (this.objectUrl) {
      URL.revokeObjectURL(this.objectUrl)
      this.objectUrl = null
    }
    this.bitmap = null
  }

  async confirm() {
    const hole = this.maskTarget.offsetWidth
    const scale = this.zoomFactor()
    const sourceSize = hole / (this.base * scale)
    const sourceX = this.bitmap.width / 2 - this.offsetX / (this.base * scale) - sourceSize / 2
    const sourceY = this.bitmap.height / 2 - this.offsetY / (this.base * scale) - sourceSize / 2

    const canvas = document.createElement("canvas")
    canvas.width = SIDE
    canvas.height = SIDE
    const context = canvas.getContext("2d")
    context.fillStyle = "#fff"
    context.fillRect(0, 0, SIDE, SIDE)
    context.drawImage(this.bitmap, sourceX, sourceY, sourceSize, sourceSize, 0, 0, SIDE, SIDE)

    const blob = await new Promise((resolve) => canvas.toBlob(resolve, "image/jpeg", 0.85))
    const file = new File([blob], "avatar.jpg", { type: "image/jpeg" })
    const transfer = new DataTransfer()
    transfer.items.add(file)
    this.inputTarget.files = transfer.files

    this.useLabelTarget.classList.add("hidden")
    this.uploadingLabelTarget.classList.remove("hidden")
    this.uploadingLabelTarget.classList.add("flex")
    this.useTarget.disabled = true
    this.useTarget.classList.remove("bg-blue-600", "hover:bg-blue-700")
    this.useTarget.classList.add("bg-blue-600/80")

    this.inputTarget.form.requestSubmit()
  }
}
