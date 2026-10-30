# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

require "application_system_test_case"

class AuthenticationTest < ApplicationSystemTestCase
  test "US-01 AC 0.6 browser Back does not reveal the directory after sign-out" do
    mock_google_auth(users(:unlinked_member))
    visit login_path
    click_button "Sign in with Google"
    assert_link "Amir Alum"
    click_link "Amir Alum"
    assert_text "979-555-0100"
    click_button "Sign Out"
    assert_selector "h1", text: "Sign in"

    page.go_back
    assert_selector "h1", text: "Sign in"
    assert_no_text "979-555-0100"
    assert_no_link "Amir Alum"
  end
end
