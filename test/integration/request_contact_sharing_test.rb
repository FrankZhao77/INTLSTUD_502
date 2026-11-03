require "test_helper"
require "csv"

class RequestContactSharingTest < ActionDispatch::IntegrationTest
  def authenticate_applicant
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(users(:manager), uid: "private-request-google",
      info: { email: "private-request@example.com", name: "Private Applicant" })
    get "/auth/google_oauth2/callback"
  end

  def attributes
    { name: "Private Applicant", graduation_year: 2026, country: "Chile", profession: "Engineer", phone: "+56 555123" }
  end

  test "US-22 0.1 0.2 request sharing defaults on and unchecked choice survives invalid then valid submission" do
    assert AccessRequest.new.share_contact_info?
    authenticate_applicant
    get new_access_request_path
    assert_select 'input[name="access_request[share_contact_info]"][type="checkbox"][checked]'
    post access_requests_path, params: { access_request: attributes.merge(name: "", share_contact_info: "0") }
    assert_response :unprocessable_entity
    assert_select 'input[name="access_request[share_contact_info]"][type="checkbox"]:not([checked])'
    post access_requests_path, params: { access_request: attributes.merge(share_contact_info: "0") }
    request = AccessRequest.find(session[:access_request_id])
    assert_not request.share_contact_info?
    sign_in_as(users(:manager))
    get access_requests_path
    assert_select "#access_request_#{request.id} details dd", text: "Do not share with other members"
    patch approve_access_request_path(request)
    assert_not request.reload.user.alumnus.share_contact_info?
  end

  test "US-22 0.2 omitted preference persists default on through approval" do
    authenticate_applicant
    post access_requests_path, params: { access_request: attributes }
    request = AccessRequest.find(session[:access_request_id])
    assert request.share_contact_info?
    sign_in_as(users(:manager))
    patch approve_access_request_path(request)
    assert request.reload.user.alumnus.share_contact_info?
  end

  test "US-22 0.3 0.4 0.5 approved private submission is hidden from other members but visible to owner manager and export" do
    request = AccessRequest.create!(attributes.merge(email: "private-request@example.com", google_uid: "private-request-google", share_contact_info: false))
    request.decide!(manager: users(:manager), decision: "approved")
    profile = request.user.alumnus
    sign_in_as(users(:member))
    [ alumnus_path(profile), alumni_path, alumni_path(q: "Private", country: "Chile") ].each do |path|
      get path
      assert_response :success
      assert_not_includes response.body, request.email
      assert_not_includes response.body, request.phone
    end
    get alumnus_path(profile)
    assert_select "dd", text: "Not shared", count: 2
    [ request.user, users(:manager) ].each do |viewer|
      OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(viewer, uid: viewer.google_uid.presence || "google-user-#{viewer.id}")
      get "/auth/google_oauth2/callback"
      get alumnus_path(profile)
      assert_includes response.body, request.email
      assert_includes response.body, request.phone
    end
    get export_alumni_path
    rows = CSV.parse(response.body.dup.force_encoding("UTF-8").delete_prefix("\uFEFF"), headers: true)
    row = rows.find { |entry| entry["Name"] == "Private Applicant" }
    assert_equal request.email, row["Email"]
    assert_equal request.phone, row["Phone"]
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(request.user, uid: request.user.google_uid)
    get "/auth/google_oauth2/callback"
    get alumnus_path(profile)
    assert_select "dd", text: "Not shared with other members"
    patch alumnus_path(profile), params: { alumnus: { share_contact_info: "1" } }
    assert profile.reload.share_contact_info?
  end

  test "US-22 link preserves either existing privacy setting instead of applying the opposite request preference" do
    [ true, false ].each_with_index do |existing_choice, index|
      profile = Alumnus.create!(first_name: "Private", last_name: "Applicant", share_contact_info: existing_choice,
                               created_by_user: users(:manager), updated_by_user: users(:manager))
      request = AccessRequest.create!(attributes.merge(email: "link-private-#{index}@example.com", google_uid: "link-private-#{index}", share_contact_info: !existing_choice))
      request.decide!(manager: users(:manager), decision: "approved", approval_choice: "link", linked_alumnus_id: profile.id)
      assert_equal existing_choice, profile.reload.share_contact_info
      assert_equal !existing_choice, request.reload.share_contact_info
      assert_equal profile, request.user.alumnus
    end
  end

  test "US-22 0.1 0.2 fallback profile form defaults on and saves unchecked privacy before publishing contacts" do
    user = users(:unlinked_member)
    sign_in_as(user)
    get my_profile_path
    assert_select 'input[name="alumnus[share_contact_info]"][type="checkbox"][checked]'
    post my_profile_path, params: { alumnus: { first_name: user.first_name, last_name: user.last_name, share_contact_info: "0",
      contact_methods_attributes: { "0" => { contact_type: "email", contact_value: user.email },
                                    "1" => { contact_type: "phone", contact_value: "+1 555123" } } } }
    profile = user.reload.alumnus
    assert_not profile.share_contact_info?
    sign_in_as(users(:member))
    get alumnus_path(profile)
    assert_not_includes response.body, user.email
    assert_not_includes response.body, "+1 555123"
  end
end
