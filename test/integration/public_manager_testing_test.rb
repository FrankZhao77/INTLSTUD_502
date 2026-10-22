require "test_helper"

class PublicManagerTestingTest < ActionDispatch::IntegrationTest
  setup do
    @previous_settings = ENV.to_h.slice("PUBLIC_MANAGER_TESTING", "APP_DEPLOYMENT")
    @previous_mode = Rails.configuration.x.public_manager_testing
    configure_mode("true", "staging")
  end

  teardown do
    %w[PUBLIC_MANAGER_TESTING APP_DEPLOYMENT].each { |key| ENV[key] = @previous_settings[key] }
    Rails.configuration.x.public_manager_testing = @previous_mode
  end

  test "verified newcomers can create records as staging managers without duplicate accounts" do
    auth = newcomer_auth
    assert_difference "User.count", 1 do
      callback(auth)
    end
    user = User.find_by!(email: "visitor@example.com")
    assert user.public_test_account?
    assert user.active?
    assert_equal "manager", user.role
    assert_nil user.password_digest
    assert_equal "visitor-google", user.google_uid
    assert_equal user.id, session[:user_id]
    assert_redirected_to alumni_path

    assert_difference "Alumnus.count", 1 do
      post alumni_path, params: { alumnus: { first_name: "Demo", last_name: "Record" } }
    end
    record = Alumnus.order(:id).last
    assert_equal user.id, record.created_by_user_id
    assert_redirected_to alumni_path

    assert_no_difference "User.count" do
      callback(auth)
    end
    assert_equal user.id, session[:user_id]
  end

  test "verified Google accounts without profile names can use the public test environment" do
    callback(newcomer_auth(info: { email: "visitor@example.com" }))
    assert_redirected_to alumni_path
    get new_alumnus_path
    assert_response :success
    assert User.find_by!(email: "visitor@example.com").public_test_account?
  end

  test "existing users gain temporary manager access without changing stored roles or names" do
    %i[alumni_student isa_member].each do |role|
      user = users(role)
      original = user.attributes.slice("role", "first_name", "last_name", "password_digest")
      sign_in_as(user)
      get new_alumnus_path
      assert_response :success
      assert_equal original, user.reload.attributes.slice(*original.keys)
      assert_not user.public_test_account?

      configure_mode("false", "staging")
      get new_alumnus_path
      assert_response :forbidden
      assert_equal original, user.reload.attributes.slice(*original.keys)
      configure_mode("true", "staging")
    end
  end

  test "turning public testing off revokes public accounts and their existing sessions" do
    auth = newcomer_auth
    callback(auth)
    user = User.find_by!(email: "visitor@example.com")
    configure_mode("false", "staging")

    get alumni_path
    assert_redirected_to login_path
    assert_nil session[:user_id]
    assert_no_difference "Alumnus.count" do
      post alumni_path, params: { alumnus: { first_name: "Not", last_name: "Allowed" } }
    end
    assert_redirected_to login_path
    assert_no_difference "User.count" do
      callback(auth)
    end
    assert_redirected_to login_path
    assert_nil session[:user_id]
    assert user.reload.public_test_account?

    sign_in_as(users(:manager))
    get new_alumnus_path
    assert_response :success
  end

  test "production configuration blocks public-only accounts and requires approval for unknown identities" do
    callback(newcomer_auth)
    configure_mode("false", "production")
    assert_no_difference "User.count" do
      callback(newcomer_auth)
      assert_redirected_to login_path
      assert_nil session[:user_id]
      callback(newcomer_auth(uid: "other-google", info: { email: "other@example.com" }))
      assert_redirected_to new_access_request_path
      assert_nil session[:user_id]
    end
    get alumni_path
    assert_redirected_to login_path
    sign_in_as(users(:isa_member))
    get new_alumnus_path
    assert_response :forbidden
  end

  test "missing opt-in settings require approval and reject request-supplied switches" do
    configure_mode(nil, nil)
    OmniAuth.config.mock_auth[:google_oauth2] = newcomer_auth
    assert_no_difference "User.count" do
      get "/auth/google_oauth2/callback", params: { PUBLIC_MANAGER_TESTING: "true", APP_DEPLOYMENT: "staging" }
    end
    assert_redirected_to new_access_request_path
    assert_nil session[:user_id]
    get alumni_path
    assert_redirected_to login_path
  end

  test "enabled public testing refuses to initialize without the staging deployment marker" do
    [ nil, "production" ].each do |deployment|
      error = assert_raises(RuntimeError) { configure_mode("true", deployment) }
      assert_match "PUBLIC_MANAGER_TESTING requires APP_DEPLOYMENT=staging", error.message
    end
  end

  test "public registration still requires a trusted provider and a verified email" do
    [ false, nil, "true" ].each do |verified|
      assert_no_difference "User.count" do
        callback(newcomer_auth(extra: { raw_info: { email_verified: verified } }))
      end
      assert_redirected_to login_path
      assert_nil session[:user_id]
    end
    assert_no_difference "User.count" do
      callback(newcomer_auth(provider: "other_provider"))
    end
    assert_redirected_to login_path
    assert_nil session[:user_id]
  end

  test "public testing does not reactivate disabled users or rebind existing Google identities" do
    user = users(:isa_member)
    user.update!(active: false)
    sign_in_as(user)
    assert_redirected_to login_path
    assert_nil session[:user_id]
    assert_not user.reload.active?

    user.update!(active: true, google_uid: "original-google")
    original = user.attributes
    callback(google_auth_for(user, uid: "replacement-google"))
    assert_redirected_to login_path
    assert_nil session[:user_id]
    assert_equal original, user.reload.attributes

    assert_no_difference "User.count" do
      callback(newcomer_auth(uid: "original-google"))
    end
    assert_redirected_to login_path
    assert_nil session[:user_id]
  end

  test "public visitors can test alumni ownership and return to manager without changing their stored role" do
    callback(newcomer_auth)
    user = User.find_by!(email: "visitor@example.com")
    patch public_testing_role_path, params: { role: "alumni_student" }
    assert_redirected_to alumni_path

    [ users_path, access_requests_path, new_alumnus_path, edit_alumnus_path(alumni(:amir)) ].each do |path|
      get path
      assert_response :forbidden
    end
    assert_no_difference "Alumnus.count" do
      post alumni_path, params: { alumnus: { first_name: "Other", last_name: "Record" } }
      assert_response :forbidden
      delete alumnus_path(alumni(:amir))
      assert_response :forbidden
    end
    patch alumnus_path(alumni(:amir)), params: { alumnus: { first_name: "Unauthorized" } }
    assert_response :forbidden
    assert_equal "Amir", alumni(:amir).reload.first_name
    assert_nil alumni(:amir).deleted_at

    assert_difference "Alumnus.count", 1 do
      post my_profile_path
    end
    profile = user.reload.alumnus
    assert_redirected_to edit_alumnus_path(profile)
    assert_equal user.id, profile.created_by_user_id
    patch alumnus_path(profile), params: { alumnus: { nationality: "Testland" } }
    assert_redirected_to alumnus_path(profile)
    assert_equal "Testland", profile.reload.nationality
    assert_no_difference "Alumnus.count" do
      post my_profile_path
    end
    assert_equal "manager", user.reload.role

    patch public_testing_role_path, params: { role: "manager" }
    get users_path
    assert_response :success
    get edit_alumnus_path(alumni(:amir))
    assert_response :success
    assert_equal "manager", user.reload.role
  end

  test "testing mode is isolated between browser sessions and resets after sign out" do
    user = users(:manager)
    sign_in_as(user)
    other_browser = open_session
    other_browser.get "/auth/google_oauth2/callback"
    patch public_testing_role_path, params: { role: "alumni_student" }
    get users_path
    assert_response :forbidden
    other_browser.get users_path
    other_browser.assert_response :success

    delete logout_path
    sign_in_as(user)
    get users_path
    assert_response :success
    assert_nil session[:public_testing_role]
  end

  test "disabling public mode ignores existing test roles and prevents role switching" do
    user = users(:isa_member)
    sign_in_as(user)
    patch public_testing_role_path, params: { role: "alumni_student" }
    get my_profile_path
    assert_response :success

    configure_mode("false", "production")
    patch public_testing_role_path, params: { role: "manager" }
    assert_response :not_found
    get my_profile_path
    assert_response :forbidden
    get users_path
    assert_response :forbidden
    assert_equal "isa_member", user.reload.role
  end

  test "invalid test roles do not change the current permission mode" do
    sign_in_as(users(:manager))
    patch public_testing_role_path, params: { role: "alumni_student" }
    [ nil, "isa_member", "administrator" ].each do |role|
      patch public_testing_role_path, params: { role: role }
      assert_response :bad_request
      get users_path
      assert_response :forbidden
    end
  end

  test "role switching requires an active authenticated account" do
    patch public_testing_role_path, params: { role: "manager" }
    assert_redirected_to login_path
    assert_nil session[:public_testing_role]

    user = users(:manager)
    sign_in_as(user)
    user.update!(active: false)
    patch public_testing_role_path, params: { role: "alumni_student" }
    assert_redirected_to login_path
    assert_nil session[:public_testing_role]
  end

  test "public manager approval still creates a linked profile for the stored requested alumni role" do
    request = AccessRequest.create!(name: "Approved Alumnus", email: "approved@example.com",
      google_uid: "approved-google", requested_role: "alumni_student", graduation_year: 2026)
    sign_in_as(users(:manager))
    patch approve_access_request_path(request)
    assert_redirected_to access_requests_path
    user = User.find_by!(email: request.email)
    assert_equal "alumni_student", user.role
    assert_equal 2026, user.alumnus.graduation_year
    assert_equal "approved", request.reload.status
  end

  private

  def configure_mode(enabled, deployment)
    ENV["PUBLIC_MANAGER_TESTING"] = enabled
    ENV["APP_DEPLOYMENT"] = deployment
    load Rails.root.join("config/initializers/public_manager_testing.rb")
  end

  def newcomer_auth(**overrides)
    google_auth_for(users(:manager), uid: "visitor-google",
      info: { email: "visitor@example.com", first_name: "Visiting", last_name: "Tester" },
      extra: { raw_info: { email_verified: true } }).merge(overrides)
  end

  def callback(auth)
    OmniAuth.config.mock_auth[:google_oauth2] = auth
    get "/auth/google_oauth2/callback"
  end
end
