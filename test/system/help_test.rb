# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/help_controller.rb.

require "application_system_test_case"

class HelpTest < ApplicationSystemTestCase
  test "a help tip opens on click, closes with Escape, and leads to the guide" do
    mock_google_auth(users(:unlinked_member))
    visit login_path
    click_button "Sign in with Google"
    assert_selector "h1", text: "Alumni directory"
    assert_no_text "capital letters do not matter"

    find("summary", text: "Help: Searching and filtering").click
    assert_text "capital letters do not matter"
    find("summary", text: "Help: Searching and filtering").send_keys(:escape)
    assert_no_text "capital letters do not matter"

    find("summary", text: "Help: Searching and filtering").click
    find("h1").click
    assert_no_text "capital letters do not matter"

    find("summary", text: "Help: Searching and filtering").click
    click_link "Read more in the guide"
    assert_selector "h1", text: "Help guide"
    assert_selector "h2", text: "Searching, sorting, and filtering"
  end
end
