import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  async upload(event) {
    const input = event.target
    const file = input.files[0]
    if (!file) return

    try {
      const resized = await this.resize(file)
      const transfer = new DataTransfer()
      transfer.items.add(resized)
      input.files = transfer.files
    } catch {
      // Not an image the browser can decode: upload the original so the server refuses it with the right message.
    }

    input.form.requestSubmit()
  }

  async resize(file) {
    const bitmap = await createImageBitmap(file)
    const side = Math.min(bitmap.width, bitmap.height)
    const sourceX = (bitmap.width - side) / 2
    const sourceY = (bitmap.height - side) / 2

    const canvas = document.createElement("canvas")
    canvas.width = 256
    canvas.height = 256
    canvas.getContext("2d").drawImage(bitmap, sourceX, sourceY, side, side, 0, 0, 256, 256)

    const blob = await new Promise((resolve) => canvas.toBlob(resolve, "image/jpeg", 0.85))
    return new File([blob], "avatar.jpg", { type: "image/jpeg" })
  }
}
