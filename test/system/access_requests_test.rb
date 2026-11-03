require "application_system_test_case"

class AccessRequestsSystemTest < ApplicationSystemTestCase
  test "unknown Google identity requests access manager approves and requester edits their profile" do
    applicant = google_auth_for(users(:manager), uid: "system-requester-google",
      info: { email: "system-requester@example.com", name: "Taylor Example" })
    OmniAuth.config.mock_auth[:google_oauth2] = applicant
    visit login_path
    click_link "Request access"
    assert_field "Name", with: "Taylor Example"
    assert_field "Google email", with: "system-requester@example.com", readonly: true
    fill_in "Name", with: "Taylor Corrected"
    # Sprint 3 US-08: requesters no longer choose a role; everyone joins as a member.
    assert_no_selector "input[type=radio][name='access_request[requested_role]']"
    fill_in "Graduation year", with: "2026"
    fill_in "Country", with: "Chile"
    fill_in "Current profession / employer", with: "Engineer"
    fill_in "Phone number", with: "+56 12345"
    fill_in "Position title", with: "Volunteer"
    fill_in "Start year", with: "2024"
    click_button "Add position"
    within all(".position-row").last do
      fill_in "Position title", with: "President"
      fill_in "Start year", with: "2024"
      fill_in "End year", with: "2025"
    end
    click_button "Request Access"
    assert_text "Your request was sent"
    assert_text "waiting for approval"
    assert_no_link "Amir Alum"

    mock_google_auth(users(:manager))
    click_link "Sign in", exact: true
    click_button "Sign in with Google"
    assert_current_path alumni_path
    click_link "Pending requests (1)"
    assert_text "Taylor Corrected"
    assert_text "system-requester@example.com"
    find("summary", text: "Taylor Corrected").click
    assert_text "Chile"
    assert_text "Engineer"
    assert_text "+56 12345"
    assert_text "Volunteer"
    assert_text "President"
    click_button "Approve"
    assert_text "Access request approved"
    assert_no_button "Approve"
    assert_no_button "Reject"
    click_button "Sign Out"
    assert_current_path login_path

    OmniAuth.config.mock_auth[:google_oauth2] = applicant
    click_button "Sign in with Google"
    assert_current_path alumni_path
    assert_link "Amir Alum"
    assert_no_link "Pending requests (0)"
    user = User.find_by!(email: "system-requester@example.com")
    assert_equal "member", user.role
    click_link "My profile"
    assert_current_path alumnus_path(user.alumnus)
    assert_selector "h1", text: "Taylor Corrected"
    click_link "Edit"
    assert_field "First name", with: "Taylor"
    assert_field "Last name", with: "Corrected"
    assert_field "Graduation year", with: "2026"
    assert_field "Country", with: "Chile"
    assert_field "Current profession / employer", with: "Engineer"
    assert_field "Phone", with: "+56 12345"
    assert_equal 2, user.alumnus.alumni_positions.count
    fill_in "Graduation year", with: "2027"
    click_button "Save"
    assert_current_path alumnus_path(user.alumnus)
    assert_equal 2027, user.alumnus.reload.graduation_year
    assert_equal user, user.alumnus.updated_by_user
  end

  test "shared request access URL starts Google sign in without an extra click" do
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(users(:manager), uid: "shared-requester-google",
      info: { email: "shared-requester@example.com", name: "Casey Example" })
    visit new_access_request_path
    assert_field "Name", with: "Casey Example"
    assert_field "Google email", with: "shared-requester@example.com", readonly: true
    assert_no_button "Continue with Google"
    assert_no_link "Amir Alum"
  end
end
