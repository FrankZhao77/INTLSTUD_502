require "application_system_test_case"

class AlumniDeletionTest < ApplicationSystemTestCase
  test "US-07 AC 0.2 0.3 0.4 0.5 0.6 cancel preserves and confirm permanently deletes" do
    record = alumni(:amir)
    name = record.full_name
    mock_google_auth(users(:manager))
    visit login_path
    click_button "Sign in with Google"
    assert_current_path alumni_path
    visit alumnus_path(record)

    dismiss_confirm "Are you sure?" do
      click_button "Delete"
    end
    assert_current_path alumnus_path(record)
    assert_selector "h1", text: name
    assert Alumnus.exists?(record.id)
    visit alumnus_path(record)
    assert_selector "h1", text: name

    accept_confirm "Are you sure?" do
      click_button "Delete"
    end
    assert_current_path alumni_path
    assert_text "Alumni record deleted"
    assert_no_link name
    assert_not Alumnus.exists?(record.id)
    fill_in "Search by name", with: name
    click_button "Search"
    assert_text "No alumni found"
    page.refresh
    assert_text "No alumni found"
  end
end
