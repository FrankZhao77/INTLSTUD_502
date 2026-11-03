//This controller was designed in part by Artifical Intelligence, so it would be worth checking over in case of error
//The prompt I used was: "Write a Stimulus controller that translates the text of a page into a different language using an external translation API. The controller should have a language selector and a status message indicating when translation is in progress. It should also handle errors gracefully and restore the original English text when the user switches back to English."
//And the context of the project was attatched as well.

import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["language", "status"]
  static values = { url: String }

  connect() {
    this.originals = []
    this.currentLanguage = "en"

    this.capturedText = new WeakSet()
    this.capturedAttributes = new WeakSet()
    this.captureOriginals(this.element)

    // Observe inserted elements only, never our own translated text mutations.
    this.observer = new MutationObserver(records => {
      const previousCount = this.originals.length
      for (const record of records) {
        for (const node of record.addedNodes) {
          if (node.nodeType === Node.ELEMENT_NODE && node.isConnected) {
            this.captureOriginals(node)
          }
        }
      }
      if (this.originals.length > previousCount && this.languageTarget.value !== "en") {
        this.change()
      }
    })
    this.observer.observe(this.element, { childList: true, subtree: true })

    // Restore English before Turbo saves a page snapshot.
    this.beforeCache = () => {
      this.abortController?.abort()
      this.restoreEnglish()
    }

    document.addEventListener("turbo:before-cache", this.beforeCache)

    let savedLanguage = "en"

    try {
      const preference = document.cookie.split("; ").find(cookie => cookie.startsWith("isa-language="))
      savedLanguage = preference ? decodeURIComponent(preference.split("=")[1]) : "en"
    } catch {
      // Translation still works if browser storage is unavailable.
    }

    const supported = Array.from(this.languageTarget.options)
      .some(option => option.value === savedLanguage)

    this.languageTarget.value = supported ? savedLanguage : "en"

    if (this.languageTarget.value !== "en") this.change()
  }

  disconnect() {
    this.abortController?.abort()
    this.observer.disconnect()
    document.removeEventListener("turbo:before-cache", this.beforeCache)
  }

  captureOriginals(root) {
    const excluded = 'script, style, noscript, textarea, code, pre, [translate="no"], .notranslate'
    if (root.closest(excluded)) return

    const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT)
    while (walker.nextNode()) {
      const node = walker.currentNode
      if (this.capturedText.has(node) || !node.textContent.trim() ||
          node.parentElement?.closest(excluded)) continue

      this.capturedText.add(node)
      this.originals.push({ node, text: node.textContent })
    }

    for (const [selector, attribute] of [
      ['input[type="submit"], input[type="button"]', "value"],
      ["[data-turbo-confirm]", "data-turbo-confirm"]
    ]) {
      const nodes = [...root.querySelectorAll(selector)]
      if (root.matches(selector)) nodes.unshift(root)
      for (const node of nodes) {
        if (node.closest(excluded)) continue
        // Each element can have both a button value and a confirmation.
        const key = node.getAttributeNode(attribute)
        if (this.capturedAttributes.has(key)) continue
        this.capturedAttributes.add(key)
        this.originals.push({ node, attribute, text: key.value })
      }
    }
  }

  restoreEnglish() {
    for (const item of this.originals) {
      this.setText(item, item.text)
    }

    document.documentElement.lang = "en"
    document.documentElement.dir = "ltr"
  }

  setText(item, text) {
    if (item.attribute) {
      item.node.setAttribute(item.attribute, text)
    } else {
      item.node.textContent = text
    }
  }

  async change() {
    const language = this.languageTarget.value
    this.abortController?.abort()
    this.originals = this.originals.filter(item => item.node.isConnected)

    if (language === "en") {
      this.restoreEnglish()
      this.currentLanguage = "en"
      this.statusTarget.textContent = ""
      this.saveLanguage("en")
      return
    }

    this.abortController = new AbortController()
    const signal = this.abortController.signal

    this.languageTarget.disabled = true
    this.statusTarget.textContent = "Translating…"

    try {
      // Translate repeated phrases only once per page.
      const texts = [...new Set(this.originals.map(item => item.text))]
      const batches = []
      let batch = []
      let characters = 0

      for (const text of texts) {
        if (text.length > 5000) {
          throw new Error("A text section is too long to translate.")
        }

        if (batch.length === 100 || characters + text.length > 5000) {
          batches.push(batch)
          batch = []
          characters = 0
        }

        batch.push(text)
        characters += text.length
      }

      if (batch.length > 0) batches.push(batch)

      const translated = new Map()

      for (const texts of batches) {
        const response = await fetch(this.urlValue, {
          method: "POST",
          credentials: "same-origin",
          signal: signal,
          headers: {
            "Content-Type": "application/json",
            "Accept": "application/json",
            "X-CSRF-Token": document.querySelector(
              'meta[name="csrf-token"]'
            ).content
          },
          body: JSON.stringify({ language: language, texts: texts })
        })

        if (!response.ok) throw new Error("Translation request failed.")

        const data = await response.json()

        if (
          !Array.isArray(data.translations) ||
          data.translations.length !== texts.length ||
          !data.translations.every(text => typeof text === "string")
        ) {
          throw new Error("Invalid translation response.")
        }

        texts.forEach((text, index) => {
          translated.set(text, data.translations[index])
        })
      }

      if (signal.aborted) return

      // Apply only after every batch succeeds.
      // textContent keeps translated text from becoming executable HTML.
      for (const item of this.originals) {
        this.setText(item, translated.get(item.text))
      }

      document.documentElement.lang = language
      document.documentElement.dir = this.languageTarget.selectedOptions[0].dataset.direction || "ltr"

      this.currentLanguage = language
      this.saveLanguage(language)
      this.statusTarget.textContent = ""
    } catch (error) {
      if (error.name !== "AbortError") {
        this.languageTarget.value = this.currentLanguage
        this.statusTarget.textContent =
          "Translation unavailable. Please try again."
      }
    } finally {
      if (this.abortController.signal === signal) this.languageTarget.disabled = false
    }
  }

  saveLanguage(language) {
    try {
      const secure = location.protocol === "https:" ? "; Secure" : ""
      document.cookie = `isa-language=${encodeURIComponent(language)}; Path=/; Max-Age=31536000; SameSite=Lax${secure}`
    } catch {
      // Saving the preference is optional.
    }
  }
}