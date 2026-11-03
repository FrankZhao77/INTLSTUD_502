// AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["rows", "row", "template", "addButton"]

  connect() {
    this.nextIndex = 0
  }

  rowTargetConnected(row) {
    this.setRequirements(row)
  }

  add() {
    let index
    // Rails strong parameters recognize numeric nested-form indices.
    do {
      index = `${this.nextIndex++}`
    } while (this.rowsTarget.querySelector(`[name*="[${index}]"]`))

    this.rowsTarget.insertAdjacentHTML("beforeend", this.templateTarget.innerHTML.replaceAll("NEW_RECORD", index))
    this.rowsTarget.lastElementChild.querySelector("[data-position-required]").focus()
  }

  remove(event) {
    const row = event.currentTarget.closest('[data-position-fields-target="row"]')
    if (row.dataset.persisted === "true") {
      row.querySelector("[data-position-destroy]").value = "1"
      row.hidden = true
      this.setRequirements(row)
    } else {
      row.remove()
    }
    this.addButtonTarget.focus()
  }

  updateRequirements(event) {
    this.setRequirements(event.currentTarget)
  }

  setRequirements(row) {
    const fields = Array.from(row.querySelectorAll("[data-position-value]"))
    const used = !row.hidden && fields.some(field => field.value.trim() !== "")
    row.querySelectorAll("[data-position-required]").forEach(field => { field.required = used })

    const startYear = row.querySelector("[data-position-start-year]")
    const legacy = row.dataset.persisted === "true" && startYear.dataset.positionOriginal === ""
    const changed = fields.some(field => field.value !== field.dataset.positionOriginal)
    startYear.required = used && (!legacy || changed)
  }
}
