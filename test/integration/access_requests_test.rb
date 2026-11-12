require "test_helper"

class AccessRequestsTest < ActionDispatch::IntegrationTest
  def applicant_auth(uid: "requester-google", email: "requester@example.com", name: "Taylor Example")
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(users(:manager),
      uid: uid, info: { email: email, name: name })
    get "/auth/google_oauth2/callback"
  end

  def submit_request(**attributes)
    post access_requests_path, params: { access_request: {
      name: "Taylor Corrected", graduation_year: 2026
    }.merge(attributes) }
  end

  def create_request(**attributes)
    AccessRequest.create!({ email: "requester@example.com", google_uid: "requester-google",
      name: "Taylor Example", graduation_year: 2026 }.merge(attributes))
  end

  test "legacy public accounts use ordinary verified requests and approval keeps their identity" do
    user = users(:unlinked_member)
    user.update!(public_test_account: true, role: "manager", google_uid: "requester-google")
    applicant_auth(email: user.email)
    assert_redirected_to new_access_request_path
    assert_nil session[:user_id]
    assert_no_difference "User.count" do
      assert_difference "AccessRequest.count", 1 do
        submit_request
      end
    end
    request = AccessRequest.find(session[:access_request_id])
    assert request.pending?
    applicant_auth(email: user.email)
    assert_redirected_to access_request_status_path
    assert_equal request.id, session[:access_request_id]
    get alumni_path
    assert_redirected_to login_path
    sign_in_as(users(:manager))
    assert_no_difference "User.count" do
      assert_difference "Alumnus.count", 1 do
        patch approve_access_request_path(request)
      end
    end
    applicant_auth(email: user.email)
    assert_redirected_to alumni_path
    assert_equal user.id, session[:user_id]
    assert user.reload.member?
    assert_not user.public_test_account?
    assert_equal "Taylor", user.alumnus.first_name
    assert_equal "Corrected", user.alumnus.last_name
    assert_equal 2026, user.alumnus.graduation_year
    get access_requests_path
    assert_response :forbidden
  end

  test "legacy pending rejection stays blocked and cannot be resubmitted" do
    user = users(:unlinked_member)
    user.update!(public_test_account: true)
    request = create_request(email: user.email)
    applicant_auth(email: user.email)
    assert_redirected_to access_request_status_path
    sign_in_as(users(:manager))
    patch reject_access_request_path(request)
    applicant_auth(email: user.email)
    assert_redirected_to access_request_status_path
    assert_equal request.id, session[:access_request_id]
    assert_nil session[:user_id]
    assert user.reload.public_test_account?
    assert_no_difference "AccessRequest.count" do
      submit_request
    end
    get alumni_path
    assert_redirected_to login_path
  end

  test "legacy inactive changed and colliding Google identities cannot apply" do
    user = users(:unlinked_member)
    [
      { active: false, google_uid: nil },
      { active: true, google_uid: "different-google" }
    ].each do |attributes|
      user.update!(attributes.merge(public_test_account: true))
      applicant_auth(email: user.email)
      assert_redirected_to login_path
      assert_nil session[:access_request_identity]
      assert_nil session[:access_request_id]
      assert_nil session[:user_id]
    end
    user.update!(google_uid: nil)
    users(:member).update!(google_uid: "requester-google")
    applicant_auth(email: user.email)
    assert_redirected_to login_path
    assert_nil session[:access_request_identity]
    assert_nil session[:user_id]
  end

  test "legacy eligibility is checked again when the verified form is submitted" do
    user = users(:unlinked_member)
    user.update!(public_test_account: true)
    applicant_auth(email: user.email)
    assert_redirected_to new_access_request_path
    user.update!(active: false)
    assert_no_difference "AccessRequest.count" do
      submit_request
    end
    assert_redirected_to login_path
    assert_nil session[:access_request_identity]
  end

  test "US-14 0.1 0.2 0.8 0.9 shareable entry verifies Google then prefills protected identity" do
    get login_path
    assert_select "a[href=?]", new_access_request_path, text: "Request access"
    get new_access_request_path
    assert_response :success
    assert_select 'input[name="access_request[name]"]', count: 0
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(users(:manager),
      uid: "requester-google", info: { email: "requester@example.com", name: "Taylor Example" })
    post "/auth/google_oauth2"
    assert_redirected_to "/auth/google_oauth2/callback"
    follow_redirect!
    assert_redirected_to new_access_request_path
    assert_nil session[:user_id]
    follow_redirect!
    assert_select 'input[name="access_request[name]"][value="Taylor Example"][translate="no"]'
    assert_select 'input[name="access_request[email]"][value="requester@example.com"][readonly][translate="no"]'
    # Sprint 3 US-08: requesters no longer choose a role; everyone joins as a member.
    assert_select 'input[name="access_request[requested_role]"]', count: 0
    assert_select 'input[name="access_request[graduation_year]"]'
  end

  test "US-14 0.3 submit uses verified identity clears it and keeps only scoped status access" do
    applicant_auth
    assert_no_difference "User.count" do
      assert_difference "AccessRequest.count", 1 do
        submit_request(email: "forged@example.com", google_uid: "forged", status: "approved", decided_by_user_id: users(:manager).id)
      end
    end
    request = AccessRequest.last
    assert_equal "requester@example.com", request.email
    assert_equal "requester-google", request.google_uid
    assert_equal "Taylor Corrected", request.name
    assert request.pending?
    assert_nil request.decided_by_user_id
    assert_nil session[:user_id]
    assert_nil session[:access_request_identity]
    assert_equal request.id, session[:access_request_id]
    assert_redirected_to access_request_status_path
    follow_redirect!
    assert_select ".flash-notice", text: /request was sent/
    assert_select "p", text: /waiting for approval/
    other_browser = open_session
    other_browser.get access_request_status_path, params: { id: request.id, email: request.email }
    other_browser.assert_redirected_to new_access_request_path
  end

  test "US-14 0.4 repeat sign in shows pending status and cannot submit another request" do
    request = create_request
    applicant_auth
    assert_redirected_to access_request_status_path
    assert_equal request.id, session[:access_request_id]
    assert_nil session[:access_request_identity]
    follow_redirect!
    assert_select "p", text: /waiting for approval/
    assert_no_difference "AccessRequest.count" do
      submit_request
    end
    assert_redirected_to new_access_request_path
  end

  test "US-14 0.5 pending and rejected applicants cannot browse search or open direct records" do
    [ nil, "pending", "rejected" ].each do |status|
      AccessRequest.delete_all
      create_request(status: status) if status
      [ alumni_path, alumni_path(q: "Amir"), alumnus_path(alumni(:amir)) ].each do |path|
        applicant_auth
        get path
        assert_redirected_to login_path
        assert_nil session[:user_id]
      end
    end
  end

  test "US-14 0.6 blank names show actionable validation without submission" do
    applicant_auth
    [ "", " " ].each do |name|
      assert_no_difference "AccessRequest.count" do
        submit_request(name: name)
      end
      assert_response :unprocessable_entity
      assert_select '[role="alert"]', text: /Name is required/
      assert_select 'input[name="access_request[graduation_year]"][value="2026"]'
      assert session[:access_request_identity]
    end
    assert_no_difference "AccessRequest.count" do
      submit_request(graduation_year: "")
    end
    assert_response :unprocessable_entity
    assert_select '[role="alert"]', text: /Graduation year/
  end

  test "verified Google single name request becomes one editable profile only after approval" do
    applicant_auth(name: "Taylor")
    assert_redirected_to new_access_request_path
    get new_access_request_path
    assert_select 'input[name="access_request[name]"][value="Taylor"]'
    assert_difference "AccessRequest.count", 1 do
      submit_request(name: "Taylor")
    end
    request = AccessRequest.find(session[:access_request_id])
    assert request.pending?
    assert_nil session[:user_id]
    get alumni_path
    assert_redirected_to login_path
    sign_in_as(users(:manager))
    assert_difference [ "User.count", "Alumnus.count" ], 1 do
      patch approve_access_request_path(request)
    end
    assert request.reload.approved?
    user = request.user
    assert_equal [ "Taylor", "" ], [ user.first_name, user.last_name ]
    profile = user.alumnus
    assert_equal [ "Taylor", "" ], [ profile.first_name, profile.last_name ]
    applicant_auth(name: "Taylor")
    assert_equal user.id, session[:user_id]
    get edit_alumnus_path(profile)
    assert_response :success
    patch alumnus_path(profile), params: { alumnus: { first_name: "Corrected", last_name: "" } }
    assert_redirected_to alumnus_path(profile)
    applicant_auth(name: "Taylor")
    assert_equal "Corrected", profile.reload.first_name
    assert_equal "", profile.last_name
    assert_equal 1, Alumnus.where(user: user).count
    get my_profile_path
    assert_redirected_to alumnus_path(profile)
  end

  test "US-14 0.7 rejection shows support and approved status invites fresh sign in" do
    request = create_request
    request.decide!(manager: users(:manager), decision: "rejected")
    applicant_auth
    follow_redirect!
    assert_select "p", text: /Access was not granted/
    assert_select 'a[translate="no"][href^="mailto:"]'
    assert_nil session[:user_id]
    request.update!(status: "approved")
    get access_request_status_path
    assert_select "p", text: /request was approved/
  end

  test "a rejected applicant can submit a new request that managers review again" do
    rejected = create_request
    rejected.decide!(manager: users(:manager), decision: "rejected")
    applicant_auth
    follow_redirect!
    assert_select "form[action=?] button", reapply_access_request_path, text: "Submit a new request"
    assert_no_difference "AccessRequest.count" do
      submit_request
    end

    post reapply_access_request_path
    assert_redirected_to new_access_request_path
    assert_nil session[:access_request_id]
    follow_redirect!
    assert_select "input[name=?][value=?]", "access_request[email]", "requester@example.com"
    assert_difference "AccessRequest.count", 1 do
      submit_request(name: "Taylor Again")
    end
    fresh = AccessRequest.find(session[:access_request_id])
    assert fresh.pending?
    assert_equal "requester-google", fresh.google_uid
    assert_equal "Taylor Again", fresh.name
    assert rejected.reload.rejected?

    applicant_auth
    assert_redirected_to access_request_status_path
    assert_equal fresh.id, session[:access_request_id]
    follow_redirect!
    assert_select "button", text: "Submit a new request", count: 0
    post reapply_access_request_path
    assert_redirected_to access_request_status_path
    assert_nil session[:access_request_identity]

    sign_in_as(users(:manager))
    get access_requests_path
    assert_select "td", text: /\ATaylor Again/
    assert_select "td", text: /\ATaylor Example/
    assert_select "td", text: "Pending", count: 1
    assert_select "td", text: "Rejected", count: 1
  end

  test "pending and approved requests and visitors without a status cannot reapply" do
    post reapply_access_request_path
    assert_redirected_to access_request_status_path

    %w[pending approved].each do |status|
      request = create_request(email: "#{status}@example.com", status: status)
      applicant_auth(email: request.email)
      assert_equal request.id, session[:access_request_id]
      assert_no_difference "AccessRequest.count" do
        post reapply_access_request_path
        submit_request
      end
      assert_nil session[:access_request_identity]
    end
  end

  test "unverified unknown identities inactive users and different bound UIDs cannot apply" do
    [ false, nil, "true" ].each do |verified|
      OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(users(:manager), uid: "new-google",
        info: { email: "new@example.com", name: "New Person" }, extra: { raw_info: { verified_email: verified } })
      get "/auth/google_oauth2/callback"
      assert_redirected_to login_path
      assert_nil session[:access_request_identity]
    end
    user = users(:unlinked_member)
    user.update!(active: false)
    sign_in_as(user)
    assert_redirected_to login_path
    assert_nil session[:access_request_identity]
    create_request
    applicant_auth(uid: "different-google")
    assert_redirected_to login_path
    assert_nil session[:access_request_id]
    assert_nil session[:access_request_identity]
  end

  test "missing Google UID and an identity already bound to another email cannot start a request" do
    users(:unlinked_member).update!(google_uid: "bound-google")
    [ nil, "", "bound-google" ].each do |uid|
      assert_no_difference [ "User.count", "AccessRequest.count" ] do
        applicant_auth(uid: uid)
      end
      assert_redirected_to login_path
      assert_nil session[:user_id]
      assert_nil session[:access_request_identity]
      assert_nil session[:access_request_id]
    end
  end

  test "client identity alone cannot submit and an account created during form entry cannot reapply" do
    assert_no_difference "AccessRequest.count" do
      submit_request(email: "requester@example.com", google_uid: "requester-google")
    end
    assert_redirected_to new_access_request_path
    applicant_auth
    User.create!(email: "requester@example.com", first_name: "Taylor", last_name: "Example", active: false)
    assert_no_difference "AccessRequest.count" do
      submit_request
    end
    assert_redirected_to login_path
    assert_nil session[:access_request_identity]
  end

  test "US-15 0.1 0.2 manager sees pending count newest first and untranslated names emails" do
    older = create_request(created_at: 2.days.ago)
    newer = create_request(email: "second@example.com", google_uid: "second-google", name: "Casey Example")
    decided = create_request(email: "decided@example.com", status: "rejected", created_at: 1.day.from_now)
    sign_in_as(users(:manager))
    get alumni_path
    assert_select "a[href=?]", access_requests_path, text: "Pending requests (2)"
    get access_requests_path
    assert_response :success
    assert_select "tbody tr" do |rows|
      assert_equal [ newer, older, decided ].map { |request| "access_request_#{request.id}" }, rows.map { |row| row["id"] }
    end
    assert_select "#access_request_#{older.id}" do
      assert_select 'summary [translate="no"]', text: older.name
      assert_select 'td[translate="no"]', text: older.email
      assert_select "td", text: older.created_at.strftime("%Y-%m-%d %H:%M UTC")
    end
  end

  test "US-15 0.3 approval grants member access with an editable profile of their own only" do
    request = create_request
    sign_in_as(users(:manager))
    assert_difference [ "Alumnus.count", "User.count" ], 1 do
      patch approve_access_request_path(request)
    end
    assert_redirected_to access_requests_path
    applicant_auth(email: request.email, uid: request.google_uid)
    assert_redirected_to alumni_path
    user = User.find(session[:user_id])
    assert_equal "member", user.role
    profile = user.alumnus
    get alumnus_path(profile)
    assert_response :success
    get edit_alumnus_path(profile)
    assert_response :success
    patch alumnus_path(profile), params: { alumnus: { graduation_year: 2027 } }
    assert_redirected_to alumnus_path(profile)
    assert_equal 2027, profile.reload.graduation_year
    assert_equal user, profile.updated_by_user
    patch alumnus_path(alumni(:amir)), params: { alumnus: { graduation_year: 2027 } }
    assert_response :forbidden
  end

  test "US-15 0.4 0.5 rejection and approval are final and decided rows have no buttons" do
    %w[approve reject].each do |decision|
      request = create_request(email: "#{decision}@example.com")
      sign_in_as(users(:manager))
      patch public_send("#{decision}_access_request_path", request)
      first_status = request.reload.status
      get access_requests_path
      assert_select "#access_request_#{request.id} form", count: 0
      assert_no_difference [ "User.count", "Alumnus.count" ] do
        patch approve_access_request_path(request)
        patch reject_access_request_path(request)
      end
      assert_equal first_status, request.reload.status
      assert_match /already been decided/, flash[:alert]
    end
  end

  test "US-15 0.6 own request cannot be decided even by direct patch" do
    request = create_request(email: users(:manager).email)
    sign_in_as(users(:manager))
    get access_requests_path
    assert_select "#access_request_#{request.id} form", count: 0
    [ approve_access_request_path(request), reject_access_request_path(request) ].each do |path|
      patch path
      assert_redirected_to access_requests_path
      assert_match /own request/, flash[:alert]
      assert request.reload.pending?
    end
  end

  test "US-15 0.7 nonmanagers cannot view or decide requests and see no queue link" do
    request = create_request
    %i[member unlinked_member].each do |role|
      sign_in_as(users(role))
      get alumni_path
      assert_select "a[href=?]", access_requests_path, count: 0
      get access_requests_path
      assert_response :forbidden
      assert_select "h1", text: "Not permitted"
      assert_select "select#language-select"
      [ approve_access_request_path(request), reject_access_request_path(request) ].each do |path|
        patch path
        assert_response :forbidden
        assert_select "h1", text: "Not permitted"
        assert_select "select#language-select"
      end
    end
    assert request.reload.pending?
  end

  test "a request submitted from another browser while the form is open yields only its scoped status" do
    applicant_auth
    request = create_request
    assert_no_difference "AccessRequest.count" do
      submit_request
    end
    assert_redirected_to access_request_status_path
    assert_equal request.id, session[:access_request_id]
    assert_nil session[:access_request_identity]
  end

  test "an identity conflict appearing while a form is open cannot reveal request status" do
    applicant_auth
    create_request(google_uid: "different-google")
    assert_no_difference "AccessRequest.count" do
      submit_request
    end
    assert_redirected_to login_path
    assert_nil session[:access_request_identity]
    assert_nil session[:access_request_id]
  end

  test "a submitted role is ignored so a request can never ask for manager access" do
    applicant_auth
    submit_request(requested_role: "manager")
    assert_equal "member", AccessRequest.find_by!(email: "requester@example.com").requested_role
  end

  test "invalid graduation year cannot bypass form constraints" do
    applicant_auth
    [ { graduation_year: 1899 }, { graduation_year: 2101 } ].each do |attributes|
      assert_no_difference "AccessRequest.count" do
        submit_request(**attributes)
      end
      assert_response :unprocessable_entity
      assert_select '[role="alert"]'
    end
  end

  test "approval conflicts preserve the pending request and explain the existing account" do
    request = create_request
    existing = User.create!(email: request.email, first_name: "Existing", last_name: "Member", role: "member")
    sign_in_as(users(:manager))
    assert_no_difference [ "User.count", "Alumnus.count" ] do
      patch approve_access_request_path(request)
    end
    assert_redirected_to access_requests_path
    assert_match /account already exists/, flash[:alert]
    assert request.reload.pending?
    assert_nil request.decided_at
    assert_nil request.decided_by_user_id
    assert_equal "member", existing.reload.role
  end

  test "a removed status record returns to the shareable entry rather than a redirect loop" do
    request = create_request
    applicant_auth
    request.destroy!
    get access_request_status_path
    assert_redirected_to new_access_request_path
    follow_redirect!
    assert_response :success
  end
end
