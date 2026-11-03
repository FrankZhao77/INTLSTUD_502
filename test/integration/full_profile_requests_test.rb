require "test_helper"

class FullProfileRequestsTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  def authenticate_applicant
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(users(:manager),
      uid: "full-google", info: { email: "full@example.com", name: "Full Applicant" })
    get "/auth/google_oauth2/callback"
  end

  def full_submission
    { name: "Full Applicant", graduation_year: 2026, country: "México", profession: "Research scientist", phone: "+52 123",
      positions_attributes: { "0" => { title: "Community liaison", start_year: "2024", end_year: "2025" },
                              "1" => { title: "Volunteer", start_year: "2026", end_year: "" } } }
  end

  test "US-14 0.1 0.2 full form protects Google identity and all typed fields from translation" do
    authenticate_applicant
    get new_access_request_path
    assert_select 'input[name="access_request[email]"][readonly][value="full@example.com"][translate="no"]'
    %w[name country profession phone].each do |field|
      assert_select "input[name='access_request[#{field}]'][translate='no']"
    end
    assert_select 'input[name="access_request[graduation_year]"][required]'
    assert_select 'input[name="access_request[positions_attributes][0][title]"][translate="no"]'
    assert_select 'form[data-action="keydown->alumni-form#preventImplicitSubmit"]'
  end

  test "US-14 0.2 0.6 invalid full submission retains optional values and creates nothing" do
    authenticate_applicant
    assert_no_difference [ "AccessRequest.count", "Alumnus.count", "User.count" ] do
      post access_requests_path, params: { access_request: full_submission.merge(graduation_year: "") }
    end
    assert_response :unprocessable_entity
    assert_select 'input[name="access_request[country]"][value="México"]'
    assert_select 'input[name="access_request[profession]"][value="Research scientist"]'
    assert_select 'input[name="access_request[phone]"][value="+52 123"]'
    assert_select 'input[name="access_request[positions_attributes][0][title]"][value="Community liaison"]'
    assert_select 'input[name="access_request[positions_attributes][0][end_year]"][value="2025"]'
  end

  test "request submission rejects title-only and end-only positions without losing values" do
    authenticate_applicant
    [ "", "2025" ].each do |end_year|
      attributes = full_submission.merge(positions_attributes: {
        "0" => { title: "Community liaison", start_year: "", end_year: end_year }
      })
      assert_no_difference [ "AccessRequest.count", "Alumnus.count", "User.count" ] do
        post access_requests_path, params: { access_request: attributes }
      end
      assert_response :unprocessable_entity
      assert_select '[role="alert"]', text: /Start year is required/i
      assert_select 'input[name="access_request[positions_attributes][0][title]"][value="Community liaison"]'
    end
  end

  test "request submission ignores all-empty added position rows" do
    authenticate_applicant
    attributes = full_submission
    attributes[:positions_attributes]["2"] = { title: "", start_year: "", end_year: "" }
    assert_difference "AccessRequest.count", 1 do
      post access_requests_path, params: { access_request: attributes }
    end
    request = AccessRequest.find(session[:access_request_id])
    assert_equal 2, request.positions.length
  end

  test "US-14 0.9 US-15 0.2 0.8 review expands every submitted value and approval transfers protected identity" do
    authenticate_applicant
    post access_requests_path, params: { access_request: full_submission.merge(email: "forged@example.com", user_id: users(:manager).id) }
    request = AccessRequest.find(session[:access_request_id])
    assert_equal "full@example.com", request.email
    assert_nil request.user_id
    sign_in_as(users(:manager))
    get access_requests_path
    assert_select "#access_request_#{request.id} details" do
      [ "Full Applicant", "México", "Research scientist", "+52 123", "Community liaison", "Volunteer" ].each do |value|
        assert_select '[translate="no"]', text: value
      end
    end
    patch approve_access_request_path(request)
    assert request.reload.approved?
    profile = request.user.alumnus
    assert_equal "México", profile.nationality
    assert_equal "Research scientist", profile.profession
    assert_equal "full@example.com", profile.contact_methods.find_by!(contact_type: "email").contact_value
    assert_equal 2, profile.alumni_positions.count
    assert_equal 2025, profile.alumni_positions.find_by!(title: "Community liaison").end_year
  end

  test "US-15 0.9 manager chooses a specific candidate and link sends existing approval mail once" do
    existing = Alumnus.create!(first_name: "Full", last_name: "Applicant", created_by_user: users(:manager), updated_by_user: users(:manager))
    authenticate_applicant
    post access_requests_path, params: { access_request: full_submission }
    request = AccessRequest.find(session[:access_request_id])
    sign_in_as(users(:manager))
    get access_requests_path
    assert_select "#access_request_#{request.id} input[name='linked_alumnus_id'][value='#{existing.id}']:not([checked])"
    assert_select "#access_request_#{request.id} button[value='link']"
    assert_select "#access_request_#{request.id} button[value='keep_separate']"
    assert_no_emails { patch approve_access_request_path(request) }
    assert request.reload.pending?
    assert_emails 1 do
      assert_no_difference "Alumnus.count" do
        patch approve_access_request_path(request), params: { approval_choice: "link", linked_alumnus_id: existing.id }
      end
      patch approve_access_request_path(request), params: { approval_choice: "link", linked_alumnus_id: existing.id }
    end
    assert_equal existing, request.reload.user.alumnus
    assert_equal "link", request.approval_choice
  end

  test "US-15 0.7 signed out cannot review or decide a full request by direct URL" do
    request = AccessRequest.create!(name: "Full Applicant", email: "full@example.com", graduation_year: 2026)
    get access_requests_path
    assert_redirected_to login_path
    patch approve_access_request_path(request), params: { approval_choice: "keep_separate" }
    assert_redirected_to login_path
    assert request.reload.pending?
  end
end
