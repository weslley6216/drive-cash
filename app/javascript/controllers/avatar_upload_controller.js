import { Controller } from "@hotwired/stimulus"

const SIDE = 256

export default class extends Controller {
  async upload(event) {
    const input = event.target
    const file = input.files[0]
    if (!file) return

    const resized = await this.resize(file).catch(() => null)
    if (resized) {
      const transfer = new DataTransfer()
      transfer.items.add(resized)
      input.files = transfer.files
    }

    input.form.requestSubmit()
  }

  async resize(file) {
    const bitmap = await createImageBitmap(file)
    const side = Math.min(bitmap.width, bitmap.height)
    const sourceX = (bitmap.width - side) / 2
    const sourceY = (bitmap.height - side) / 2

    const canvas = document.createElement("canvas")
    canvas.width = SIDE
    canvas.height = SIDE
    const context = canvas.getContext("2d")
    context.fillStyle = "#fff"
    context.fillRect(0, 0, SIDE, SIDE)
    context.drawImage(bitmap, sourceX, sourceY, side, side, 0, 0, SIDE, SIDE)

    const blob = await new Promise((resolve) => canvas.toBlob(resolve, "image/jpeg", 0.85))
    if (!blob) throw new Error("JPEG encoding failed")

    return new File([blob], "avatar.jpg", { type: "image/jpeg" })
  }
}
