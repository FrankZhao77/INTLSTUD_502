// AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.
// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"

// Do not display private DOM restored from the browser's back-forward cache.
window.addEventListener("pagehide", () => {
  if (document.body.dataset.privatePage === "true") document.body.hidden = true
})

window.addEventListener("pageshow", (event) => {
  if (event.persisted && document.body.dataset.privatePage === "true") {
    window.location.reload()
  } else {
    document.body.hidden = false
  }
})
