require "test_helper"

class PublicFeatureTestingTest < ActionDispatch::IntegrationTest
  setup do
    @previous_public_mode = Rails.configuration.x.public_manager_testing
    Rails.configuration.x.public_manager_testing = true
  end

  teardown do
    Rails.configuration.x.public_manager_testing = @previous_public_mode
  end

  test "fresh Google entry provisions an unapproved member and defaults only the session to manager" do
    mock_identity
    assert_difference "User.count", 1 do
      google_entry
    end
    assert_redirected_to alumni_path
    user = User.find(session[:user_id])
    assert user.active?
    assert user.public_test_account?
    assert_equal "member", user.role
    assert_not user.manager?
    assert_equal "feature-google", user.google_uid
    get users_path
    assert_response :success
  end

  test "legacy Google entry preserves stored roles and unapproved status" do
    user = users(:unlinked_member)
    user.update!(public_test_account: true, role: "member")
    mock_google_auth(user)
    assert_no_difference "User.count" do
      google_entry
    end
    assert_redirected_to alumni_path
    get users_path
    assert_response :success
    assert_equal "member", user.reload.role
    assert user.public_test_account?
  end

  test "each preview enforces real authorization without changing stored roles" do
    user = users(:unlinked_member)
    sign_in_as(user)
    %w[manager member].each do |role|
      patch public_testing_role_path, params: { role: role }
      assert_response :redirect
      assert_equal role, session[:public_testing_role]
      get users_path
      assert_response(role == "manager" ? :success : :forbidden)
      get my_profile_path
      assert_response(role == "member" ? :success : :forbidden)
      assert_equal "member", user.reload.role
    end
    # Sprint 3 US-08: the retired roles can no longer be previewed.
    %w[alumni_student isa_member].each do |role|
      patch public_testing_role_path, params: { role: role }
      assert_response :bad_request
    end
  end

  test "disabled mode ignores existing previews and rejects legacy sign in" do
    user = users(:unlinked_member)
    sign_in_as(user)
    patch public_testing_role_path, params: { role: "manager" }
    Rails.configuration.x.public_manager_testing = false
    get users_path
    assert_response :forbidden
    patch public_testing_role_path, params: { role: "manager" }
    assert_response :not_found
    user.update!(public_test_account: true)
    get alumni_path
    assert_redirected_to login_path
    sign_in_as(user)
    assert_redirected_to new_access_request_path
    assert_nil session[:user_id]
  end

  test "public entry preserves access request identity collision guards" do
    AccessRequest.create!(email: "feature@example.com", google_uid: "original-google",
      name: "Feature Tester")
    mock_identity
    assert_no_difference "User.count" do
      google_entry
    end
    assert_redirected_to login_path
    assert_nil session[:user_id]
    request_entry
    assert_redirected_to login_path
    assert_nil session[:user_id]
  end

  test "fresh explicit request verifies identity without provisioning and can be approved" do
    mock_identity
    assert_no_difference "User.count" do
      request_entry
    end
    assert_redirected_to new_access_request_path
    assert_nil session[:user_id]
    follow_redirect!
    assert_select "form[action=?]", access_requests_path
    submit_request
    access_request = AccessRequest.find(session[:access_request_id])
    assert access_request.pending?
    sign_in_as(users(:manager))
    patch approve_access_request_path(access_request)
    assert access_request.reload.approved?
    user = User.find_by!(email: "feature@example.com")
    assert_not user.public_test_account?
    assert_equal "member", user.role
  end

  test "signed in legacy tester can request real approval and adoption retains its id" do
    user = users(:unlinked_member)
    user.update!(public_test_account: true)
    sign_in_as(user)
    mock_google_auth(user)
    assert_no_difference "User.count" do
      request_entry
      assert_redirected_to new_access_request_path
      assert_nil session[:user_id]
      submit_request
      access_request = AccessRequest.find(session[:access_request_id])
      sign_in_as(users(:manager))
      patch approve_access_request_path(access_request)
      assert access_request.reload.approved?
    end
    assert_not user.reload.public_test_account?
    assert_equal "member", user.role
  end

  test "normal public entry never deletes or resets pending and rejected requests" do
    mock_identity
    request_entry
    submit_request
    access_request = AccessRequest.find(session[:access_request_id])
    %w[pending rejected].each do |status|
      access_request.update!(status: status)
      original = access_request.attributes
      mock_identity
      google_entry
      assert_redirected_to alumni_path
      assert_equal original, access_request.reload.attributes
      request_entry
      assert_redirected_to access_request_status_path
      assert_nil session[:user_id]
      assert_equal access_request.id, session[:access_request_id]
      assert_equal original, access_request.reload.attributes
    end
  end

  test "approved accounts still authenticate through explicit request entry" do
    user = users(:member)
    mock_google_auth(user)
    assert_no_difference [ "User.count", "AccessRequest.count" ] do
      request_entry
    end
    assert_redirected_to alumni_path
    assert_equal user.id, session[:user_id]
    assert_equal "member", user.reload.role
  end

  test "abandoned request page does not hijack a normal Google sign in" do
    mock_identity
    get new_access_request_path
    assert session[:access_request_intent]
    get login_path
    google_entry
    assert_redirected_to alumni_path
    assert session[:user_id]
    assert_nil session[:access_request_intent]
  end

  test "inactive accounts and mismatched or colliding identities are denied for both entry intents" do
    user = users(:unlinked_member)
    user.update!(public_test_account: true, google_uid: "bound-google")
    [ false, true ].each do |explicit_request|
      user.update!(active: false)
      OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(user, uid: "bound-google")
      explicit_request ? request_entry : google_entry
      assert_redirected_to login_path
      assert_nil session[:user_id]
      user.update!(active: true)
      OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(user, uid: "different-google")
      explicit_request ? request_entry : google_entry
      assert_redirected_to login_path
      assert_nil session[:user_id]
      mock_identity(uid: "bound-google")
      assert_no_difference "User.count" do
        explicit_request ? request_entry : google_entry
      end
      assert_redirected_to login_path
      assert_nil session[:user_id]
      assert_equal "bound-google", user.reload.google_uid
    end
  end

  private

  def mock_identity(uid: "feature-google")
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(users(:unlinked_member),
      uid: uid, info: { email: "feature@example.com", name: "Feature Tester" })
  end

  def google_entry(request_access: false)
    path = request_access ? "/auth/google_oauth2?entry_intent=request_access" : "/auth/google_oauth2"
    post path
    assert_redirected_to "/auth/google_oauth2/callback"
    follow_redirect!
  end

  def request_entry
    get new_access_request_path
    assert_response :success
    assert_nil session[:user_id]
    google_entry(request_access: true)
  end

  def submit_request
    post access_requests_path, params: { access_request: {
      name: "Feature Tester", graduation_year: 2026
    } }
    assert_redirected_to access_request_status_path
  end
end
