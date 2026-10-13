// AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/help_controller.rb.
import { Controller } from "@hotwired/stimulus"

// Enhances the <details> "?" help tips: Escape and outside clicks close them,
// and an open tip is nudged back inside the viewport.
export default class extends Controller {
  static targets = ["body"]

  reposition() {
    this.bodyTarget.style.left = ""
    if (!this.element.open) return

    const margin = 16
    const box = this.bodyTarget.getBoundingClientRect()
    const overflow = box.right - (document.documentElement.clientWidth - margin)
    if (overflow > 0) this.bodyTarget.style.left = `${-Math.min(overflow, box.left - margin)}px`
  }

  close() {
    if (!this.element.open) return

    this.element.open = false
    this.element.querySelector("summary").focus()
  }

  closeOutside(event) {
    if (!this.element.contains(event.target)) this.element.open = false
  }
}
