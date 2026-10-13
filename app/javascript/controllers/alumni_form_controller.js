// AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  preventImplicitSubmit(event) {
    if (event.key !== "Enter" || event.isComposing) return

    if (event.target.matches('input[type="text"], input[type="email"], input[type="tel"], input[type="number"]')) {
      event.preventDefault()
    }
  }
}
