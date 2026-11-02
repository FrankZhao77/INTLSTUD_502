# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

require "test_helper"

class SessionsTest < ActionDispatch::IntegrationTest
  test "US-01 AC 0.1 registered Google accounts enter the directory with their assigned roles" do
    { manager: "manager", member: "member", unlinked_member: "member" }.each do |fixture, role|
      user = users(fixture)
      sign_in_as(user)
      assert_redirected_to alumni_path
      assert_equal user.id, session[:user_id]
      follow_redirect!
      assert_response :success
      assert_equal role, user.reload.role
      assert_select "header [translate='no']", text: [ user.first_name, user.last_name ].compact_blank.join(" ")
      assert_select "header .user-role", text: role.capitalize
      delete logout_path
    end
  end

  test "registered manager using Google Request access retains identity and role without registering again" do
    manager = users(:manager)
    manager.update!(google_uid: "existing-manager-google")
    original_identity = manager.attributes.slice("id", "email", "google_uid", "first_name", "last_name", "role", "active")
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(manager, uid: manager.google_uid)

    assert_no_difference [ "User.count", "AccessRequest.count", "Alumnus.count" ] do
      get new_access_request_path
      assert_response :success
      post "/auth/google_oauth2"
      assert_redirected_to "/auth/google_oauth2/callback"
      follow_redirect!
      assert_redirected_to alumni_path
      assert_equal manager.id, session[:user_id]
      assert_nil session[:access_request_identity]
      assert_nil session[:access_request_id]
      post access_requests_path, params: { access_request: {
        name: "Replacement Person", graduation_year: 2026
      } }
      assert_redirected_to new_access_request_path
      follow_redirect!
      assert_redirected_to alumni_path
    end

    assert_equal original_identity, manager.reload.attributes.slice(*original_identity.keys)
  end

  test "US-01 AC 0.2 canceled or failed Google sign-in clears authentication and displays an error" do
    sign_in_as(users(:manager))
    OmniAuth.config.mock_auth[:google_oauth2] = :invalid_credentials
    get "/auth/google_oauth2/callback"
    assert_redirected_to %r{/auth/failure}
    follow_redirect!
    assert_redirected_to login_path
    assert_nil session[:user_id]
    follow_redirect!
    assert_response :success
    assert flash[:alert].present?
    get alumni_path
    assert_redirected_to login_path
  end

  test "US-14 AC 0.1 unregistered Google accounts request access without creating users" do
    sign_in_as(users(:manager))
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(users(:manager),
      uid: "unknown-google", info: { email: "unknown@example.com" })
    assert_no_difference "User.count" do
      get "/auth/google_oauth2/callback"
    end
    assert_redirected_to new_access_request_path
    assert_nil session[:user_id]
    assert_equal "unknown@example.com", session[:access_request_identity]["email"]
  end

  test "US-01 AC 0.4 signed-out deep links require sign-in" do
    get alumnus_path(alumni(:amir))
    assert_redirected_to login_path
    assert_nil session[:user_id]
  end

  test "US-01 AC 0.5 authenticated pages offer a working Sign Out button" do
    sign_in_as(users(:manager))
    [ alumni_path, alumnus_path(alumni(:amir)) ].each do |path|
      get path
      assert_select "form[action=?][method=post]", logout_path do
        assert_select "input[name=_method][value=delete]"
        assert_select "button", "Sign Out"
      end
    end
    delete logout_path
    assert_redirected_to login_path
    assert_nil session[:user_id]
    get alumni_path
    assert_redirected_to login_path
  end

  test "US-25 AC 0.1 the ISA logo links to the directory on signed-in and signed-out pages" do
    [ login_path, help_path ].each do |path|
      get path
      assert_select "header a.site-name[href=?] img.site-logo[alt='']", root_path
    end

    sign_in_as(users(:manager))
    [ alumni_path, alumnus_path(alumni(:amir)), users_path, help_path ].each do |path|
      get path
      assert_select "header a.site-name[href=?] img.site-logo[alt='']", root_path
      assert_select "header a.site-name", /ISA Alumni Directory/
    end

    get root_path
    assert_response :success
    assert_select "h1", /Directory/
  end

  test "US-25 AC 0.1 the ISA logo also appears on Not permitted pages" do
    sign_in_as(users(:member))
    get users_path
    assert_response :forbidden
    assert_select "header a.site-name[href=?] img.site-logo", root_path
  end

  test "accounts left over from open testing lose access and must request it" do
    user = users(:unlinked_member)
    sign_in_as(user)
    user.update!(public_test_account: true)
    get alumni_path
    assert_redirected_to login_path

    sign_in_as(user)
    assert_redirected_to new_access_request_path
    assert_nil session[:user_id]
    assert_equal "member", user.reload.role
  end

  test "Google sign-in does not create an account for an unknown identity" do
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(users(:manager),
      uid: "new-google", info: { email: "new-person@example.com", name: "New Person" })
    assert_no_difference "User.count" do
      post "/auth/google_oauth2"
      follow_redirect!
    end
    assert_redirected_to new_access_request_path
    assert_nil session[:user_id]
  end

  test "approved accounts sign in normally from the Request access page" do
    user = users(:member)
    mock_google_auth(user)
    get new_access_request_path
    assert_response :success
    assert_no_difference [ "User.count", "AccessRequest.count" ] do
      post "/auth/google_oauth2"
      follow_redirect!
    end
    assert_redirected_to alumni_path
    assert_equal user.id, session[:user_id]
  end

  test "pages show the normal sign-in without any testing banner" do
    get login_path
    assert_select "button", "Sign in with Google"
    assert_select "#public-testing-heading", 0
    assert_no_match(/feature testing/i, response.body)
  end

  test "US-01 AC 0.6 signed-out directory cannot be reused through HTTP or Turbo caches" do
    sign_in_as(users(:manager))
    [ alumni_path, alumnus_path(alumni(:amir)) ].each do |path|
      get path
      assert_includes response.headers["Cache-Control"], "no-store"
      assert_select 'meta[name="turbo-cache-control"][content="no-cache"]'
    end
    delete logout_path
    get alumni_path
    assert_redirected_to login_path
    assert_includes response.headers["Cache-Control"], "no-store"
  end

  test "deactivating an account revokes its existing session and rejects subsequent sign-in" do
    user = users(:unlinked_member)
    sign_in_as(user)
    user.update!(active: false)
    get alumni_path
    assert_redirected_to login_path
    assert_nil session[:user_id]
    sign_in_as(user)
    assert_redirected_to login_path
    assert_nil session[:user_id]
  end

  test "deleting an account revokes its existing session" do
    user = users(:unlinked_member)
    sign_in_as(user)
    user.destroy!
    get alumni_path
    assert_redirected_to login_path
    assert_nil session[:user_id]
  end

  test "a changed Google identity clears any existing session without rebinding" do
    user = users(:manager)
    sign_in_as(user)
    original_uid = user.reload.google_uid
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(user, uid: "different-google")
    get "/auth/google_oauth2/callback"
    assert_redirected_to login_path
    assert_nil session[:user_id]
    assert_equal original_uid, user.reload.google_uid
  end

  test "unverified or missing Google email verification is denied" do
    [ false, nil, "true" ].each do |verified|
      sign_in_as(users(:manager))
      OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(users(:manager),
        extra: { raw_info: { verified_email: verified } })
      get "/auth/google_oauth2/callback"
      assert_redirected_to login_path
      assert_nil session[:user_id]
    end
  end

  test "Google email_verified metadata is accepted and outside return URLs are ignored" do
    user = users(:member)
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(user,
      extra: { raw_info: { email_verified: true } })
    get "/auth/google_oauth2/callback", params: { return_to: "https://outside.example/" }
    assert_redirected_to alumni_path
    assert_equal user.id, session[:user_id]
  end

  test "request parameters cannot substitute for the trusted OAuth identity" do
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(users(:manager),
      provider: "other_provider")
    get "/auth/google_oauth2/callback", params: {
      provider: "google_oauth2", uid: "forged", email: users(:manager).email, verified_email: true
    }
    assert_redirected_to login_path
    assert_nil session[:user_id]
    assert_nil users(:manager).reload.google_uid
  end
end
