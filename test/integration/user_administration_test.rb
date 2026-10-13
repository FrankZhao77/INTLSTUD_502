require "test_helper"

class UserAdministrationTest < ActionDispatch::IntegrationTest
  test "US-08 0.1 manager sees every account with private identity and stored role" do
    users(:isa_member).update!(active: false)
    sign_in_as(users(:manager))
    get alumni_path
    assert_select "nav a[href=?]", users_path, text: "Users"
    get users_path
    assert_response :success
    User.find_each do |user|
      assert_select "#user_#{user.id}" do
        assert_select 'td[translate="no"]', text: "#{user.first_name} #{user.last_name}"
        assert_select 'td[translate="no"]', text: user.email
        assert_select "option[selected][value=?]", user.role
        assert_select "td", text: user.active? ? "Active" : "Inactive"
      end
    end
  end

  test "US-08 0.2 role changes accept enum values and ignore privileged extra parameters" do
    sign_in_as(users(:manager))
    user = users(:isa_member)
    original = user.attributes.slice("email", "first_name", "google_uid", "public_test_account", "active")
    %w[manager alumni_student isa_member].each do |role|
      patch user_path(user), params: { user: { role: role, active: false, email: "replacement@example.com", first_name: "Replacement", google_uid: "replacement", public_test_account: true } }
      assert_redirected_to users_path
      assert_equal "User role updated.", flash[:notice]
      assert_equal role, user.reload.role
      assert_equal original, user.attributes.slice(*original.keys)
    end
    patch user_path(user), params: { user: { role: "administrator" } }
    assert_response :unprocessable_entity
    assert_equal "isa_member", user.reload.role
    assert_select '[role="alert"]', text: /Role/
  end

  test "US-08 0.3 existing sessions and next sign in use the changed role" do
    user = users(:isa_member)
    member_session = open_session
    member_session.sign_in_as(user)
    sign_in_as(users(:manager))
    patch user_path(user), params: { user: { role: "manager" } }
    member_session.get users_path
    member_session.assert_response :success
    patch user_path(user), params: { user: { role: "isa_member" } }
    member_session.get users_path
    member_session.assert_response :forbidden
    member_session.sign_in_as(user.reload)
    member_session.get users_path
    member_session.assert_response :forbidden
  end

  test "US-08 0.4 last manager cannot demote or deactivate self" do
    manager = users(:manager)
    sign_in_as(manager)
    patch user_path(manager), params: { user: { role: "isa_member" } }
    assert_response :unprocessable_entity
    assert_select '[role="alert"]', text: /last active manager/
    assert_equal "manager", manager.reload.role
    patch deactivate_user_path(manager)
    assert_response :unprocessable_entity
    assert manager.reload.active?
    assert_equal manager.id, session[:user_id]
  end

  test "another active manager permits self demotion and self deactivation clears the session" do
    manager = users(:manager)
    users(:isa_member).update!(role: "manager")
    sign_in_as(manager)
    patch user_path(manager), params: { user: { role: "alumni_student" } }
    assert_redirected_to alumni_path
    get users_path
    assert_response :forbidden
    manager.reload.update!(role: "manager")
    patch deactivate_user_path(manager)
    assert_redirected_to login_path
    assert_nil session[:user_id]
    assert_not manager.reload.active?
    assert_equal "manager", manager.role
  end

  test "US-08 0.5 and 0.6 deactivate revokes existing session and OAuth while reactivate preserves role" do
    user = users(:alumni_student)
    member_session = open_session
    member_session.sign_in_as(user)
    sign_in_as(users(:manager))
    patch deactivate_user_path(user), params: { user: { role: "manager" } }
    assert_redirected_to users_path
    assert_equal "User deactivated.", flash[:notice]
    member_session.get alumni_path
    member_session.assert_redirected_to login_path
    member_session.sign_in_as(user.reload)
    member_session.assert_redirected_to login_path
    assert_equal "This account has been deactivated. Contact support for help.", member_session.flash[:alert]
    assert_nil member_session.session[:user_id]
    patch reactivate_user_path(user), params: { user: { role: "manager" } }
    assert_redirected_to users_path
    assert_equal "User reactivated.", flash[:notice]
    assert_equal "alumni_student", user.reload.role
    member_session.sign_in_as(user)
    member_session.assert_redirected_to alumni_path
    member_session.get edit_alumnus_path(alumni(:amir))
    member_session.assert_response :success
    member_session.get users_path
    member_session.assert_response :forbidden
  end

  test "US-08 0.7 other roles cannot list or directly mutate users" do
    %i[alumni_student isa_member].each do |role|
      sign_in_as(users(role))
      get alumni_path
      assert_select "nav a[href=?]", users_path, count: 0
      get users_path
      assert_response :forbidden
      assert_equal "Not permitted", response.body
      user = users(:manager)
      original = user.attributes
      patch user_path(user), params: { user: { role: "isa_member" } }
      assert_response :forbidden
      patch deactivate_user_path(user)
      assert_response :forbidden
      patch reactivate_user_path(user)
      assert_response :forbidden
      assert_equal original, user.reload.attributes
    end
  end

  test "inactive account messages require the verified bound Google identity" do
    user = users(:isa_member)
    user.update!(active: false, google_uid: "original-google")
    [
      google_auth_for(user, uid: "replacement-google"),
      google_auth_for(user, uid: "original-google", extra: { raw_info: { verified_email: false } })
    ].each do |auth|
      OmniAuth.config.mock_auth[:google_oauth2] = auth
      get "/auth/google_oauth2/callback"
      assert_redirected_to login_path
      assert_nil session[:user_id]
      assert_not_equal "This account has been deactivated. Contact support for help.", flash[:alert]
      assert_equal "original-google", user.reload.google_uid
    end
    user.update_access(active: true)
    mock_google_auth(user)
    get "/auth/google_oauth2/callback"
    assert_redirected_to login_path
    assert_nil session[:user_id]
    assert_equal "original-google", user.reload.google_uid
  end

  test "signed out direct requests require authentication" do
    get users_path
    assert_redirected_to login_path
    patch user_path(users(:manager)), params: { user: { role: "isa_member" } }
    assert_redirected_to login_path
    patch deactivate_user_path(users(:manager))
    assert_redirected_to login_path
    patch reactivate_user_path(users(:manager))
    assert_redirected_to login_path
  end
end
