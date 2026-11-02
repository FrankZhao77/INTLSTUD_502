# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

require "application_system_test_case"

class AlumniCreationTest < ApplicationSystemTestCase
  setup do
    mock_google_auth(users(:manager))
    visit login_path
    click_button "Sign in with Google"
    click_link "Add Alumni"
  end

  test "US-04 AC 0.1 0.2 0.3 0.6 0.7 manager adds and corrects a record without losing history" do
    fill_in "First name", with: "Nadia"
    fill_in "Last name", with: "Rahman"
    fill_in "Graduation year", with: "2025"
    fill_in "Email", with: "not-an-email"
    fill_in "Phone", with: "979-555-0199"
    within all(".position-row").first do
      fill_in "Position title", with: "President"
      fill_in "Start year", with: "2023"
      fill_in "End year", with: "2024"
    end

    click_button "Add position"
    within all(".position-row").last do
      fill_in "Position title", with: "Treasurer"
      fill_in "Start year", with: "2024"
    end
    click_button "Add position"
    within all(".position-row").last do
      fill_in "Position title", with: "President"
      fill_in "Start year", with: "2020"
      click_button "Remove position"
    end
    click_button "Save"

    assert_selector "[role='alert']", text: "Please correct the following errors"
    assert_field "First name", with: "Nadia"
    assert_field "Last name", with: "Rahman"
    assert_field "Graduation year", with: "2025"
    assert_field "Email", with: "not-an-email"
    assert_field "Phone", with: "979-555-0199"
    assert_selector ".position-row", count: 2
    within all(".position-row").first do
      assert_field "Position title", with: "President"
      assert_field "Start year", with: "2023"
      assert_field "End year", with: "2024"
    end
    within all(".position-row").last do
      assert_field "Position title", with: "Treasurer"
      assert_field "Start year", with: "2024"
      assert_field "End year", with: ""
    end
    assert_nil Alumnus.find_by(first_name: "Nadia", last_name: "Rahman")

    fill_in "Email", with: "nadia@example.com"
    click_button "Save"
    assert_current_path alumni_path
    assert_text "Alumni record created"
    click_link "Nadia Rahman"
    assert_selector "h1", text: "Nadia Rahman"
    assert_text "2025"
    assert_text "nadia@example.com"
    assert_text "979-555-0199"
    within ".positions-table" do
      assert_selector "tbody tr", count: 2
      assert_selector "tr", text: "President 2023 – 2024"
      assert_selector "tr", text: "Treasurer 2024 – to present"
    end
  end

  test "US-04 AC 0.4 manager can create an alumnus with only a name" do
    fill_in "First name", with: "Leila"
    fill_in "Last name", with: "Hassan"
    click_button "Save"

    assert_current_path alumni_path
    click_link "Leila Hassan"
    assert_selector "h1", text: "Leila Hassan"
    alumnus = Alumnus.find_by!(first_name: "Leila", last_name: "Hassan")
    assert_nil alumnus.graduation_year
    assert_empty alumnus.contact_methods
    assert_empty alumnus.alumni_positions
    assert_text "Not provided"
  end

  test "Enter in form fields does not save until the Save button is activated" do
    assert_difference("Alumnus.count", 1) do
      fill_in "First name", with: "Keyboard"
      fill_in "Last name", with: "Draft"
      find_field("Last name").send_keys(:enter)
      fill_in "Last name", with: "Confirmed"
      fill_in "Email", with: "draft@example.com"
      find_field("Email").send_keys(:enter)
      fill_in "Email", with: "confirmed@example.com"
      click_button "Add position"
      within all(".position-row").last do
        fill_in "Position title", with: "Treasurer"
        fill_in "Start year", with: "2023"
        find_field("Start year").send_keys(:enter)
        fill_in "Start year", with: "2024"
      end
      find('input[type="submit"][value="Save"]').send_keys(:enter)
      assert_current_path alumni_path
    end

    record = Alumnus.find_by!(first_name: "Keyboard", last_name: "Confirmed")
    assert_equal "confirmed@example.com", record.contact_methods.find_by!(contact_type: "email").contact_value
    assert_equal [ 2024 ], record.alumni_positions.pluck(:start_year)
    click_link "Keyboard Confirmed"
    click_link "Edit"
    fill_in "First name", with: "Unfinished"
    find_field("First name").send_keys(:enter)
    fill_in "First name", with: "Finished"
    find('input[type="submit"][value="Save"]').send_keys(:enter)
    assert_current_path alumnus_path(record)
    assert_equal "Finished", record.reload.first_name
  end
end
