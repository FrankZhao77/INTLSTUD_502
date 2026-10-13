# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

require "application_system_test_case"

class AlumniEditingTest < ApplicationSystemTestCase
  test "manager corrects an invalid edit while contact and history removal remain atomic" do
    record = alumni(:amir)
    email = contact_methods(:amir_email)
    removed_term = record.alumni_positions.first
    original_first_name = record.first_name
    mock_google_auth(users(:manager))
    visit login_path
    click_button "Sign in with Google"
    assert_current_path alumni_path
    visit alumnus_path(record)
    click_link "Edit"
    assert_field "First name", with: original_first_name
    fill_in "First name", with: ""
    fill_in "Email", with: ""
    within all(".position-row").first do
      removed_term = AlumniPosition.find(find('input[name$="[id]"]', visible: false).value)
      click_button "Remove position"
    end
    click_button "Save"
    assert_selector "[role=alert]"
    assert_equal original_first_name, record.reload.first_name
    assert ContactMethod.exists?(email.id)
    assert AlumniPosition.exists?(removed_term.id)
    fill_in "First name", with: "Edited"
    fill_in "Email", with: "replacement@example.com"
    click_button "Add position"
    within all(".position-row").last do
      select "Treasurer", from: "Position"
      fill_in "Start year", with: "2030"
    end
    click_button "Save"
    assert_current_path alumnus_path(record)
    assert_selector "h1", text: "Edited"
    assert_text "replacement@example.com"
    assert_text "Treasurer 2030 – to present"
    assert_not ContactMethod.exists?(email.id)
    assert_not AlumniPosition.exists?(removed_term.id)
    assert_equal 1, record.reload.contact_methods.where(contact_type: "email").count
  end

  test "US-16 linked owner corrects year errors and saves repeated ongoing terms" do
    record = alumni(:amir)
    mock_google_auth(users(:alumni_student))
    visit login_path
    click_button "Sign in with Google"
    assert_current_path alumni_path
    visit edit_alumnus_path(record)

    click_button "Add position"
    within all(".position-row").last do
      select "President", from: "Position"
    end
    click_button "Save"
    assert_selector "[role=alert]", text: /Start year can't be blank/i
    assert_equal 2, record.alumni_positions.count
    within all(".position-row").last do
      assert_selector :select, "Position", selected: "President"
      fill_in "Start year", with: "2027"
      fill_in "End year", with: "2026"
    end
    click_button "Save"
    assert_selector "[role=alert]", text: /End year must be greater than or equal to 2027/i
    assert_equal 2, record.alumni_positions.count
    within all(".position-row").last do
      assert_field "Start year", with: "2027"
      assert_field "End year", with: "2026"
      fill_in "End year", with: ""
    end
    click_button "Save"
    assert_current_path alumnus_path(record)
    assert_selector ".positions-table tbody tr", count: 3
    assert_selector ".positions-table tbody tr:first-child", text: "President 2027 – to present"
    assert_selector ".positions-table tbody tr", text: "President 2022 – 2024"

    click_link "Edit"
    within all(".position-row").find { |row| row.has_field?("Start year", with: "2027") } do
      click_button "Remove position"
    end
    click_button "Save"
    assert_current_path alumnus_path(record)
    assert_no_selector ".positions-table tbody tr", text: "President 2027 – to present"
    assert_selector ".positions-table tbody tr", text: "President 2022 – 2024"
  end
end
