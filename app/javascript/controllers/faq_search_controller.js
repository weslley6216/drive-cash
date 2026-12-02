import { Controller } from "@hotwired/stimulus"

const normalize = (text) => text.trim().normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase()

export default class extends Controller {
  static targets = ["item", "empty", "message"]
  static values = { emptyMessage: String }

  filter(event) {
    const term = event.target.value
    const normalizedTerm = normalize(term)

    let visibleCount = 0
    this.itemTargets.forEach((item) => {
      const matches = normalize(item.textContent).includes(normalizedTerm)
      item.classList.toggle("hidden", !matches)
      if (matches) visibleCount += 1
    })

    this.emptyTarget.classList.toggle("hidden", visibleCount > 0)
    this.messageTarget.textContent = this.emptyMessageValue.replace("%{term}", term)
  }
}
