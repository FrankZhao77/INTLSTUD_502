# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1000 ] do |options|
    options.binary = ENV["CHROME_BIN"] if ENV["CHROME_BIN"].present?
    options.add_argument("--no-sandbox") if ENV["CHROME_NO_SANDBOX"] == "1"
    options.add_argument("--disable-dev-shm-usage")
  end
end
