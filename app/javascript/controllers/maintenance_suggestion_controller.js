import { Controller } from '@hotwired/stimulus'

export default class extends Controller {
  static targets = ['name', 'kind', 'interval', 'help', 'suggestion']

  pick({ params: { name, kind, interval }, currentTarget }) {
    this.nameTarget.value = name

    this.kindTargets.forEach((radio) => {
      radio.checked = radio.value === kind
    })

    this.intervalTarget.value = String(interval)
    this.intervalTarget.dispatchEvent(new Event('input', { bubbles: true }))

    this.helpTarget.classList.remove('hidden')

    this.suggestionTargets.forEach((button) => {
      button.setAttribute('aria-pressed', String(button === currentTarget))
    })
  }
}
