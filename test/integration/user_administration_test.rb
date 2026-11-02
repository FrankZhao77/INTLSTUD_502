require "test_helper"

class UserAdministrationTest < ActionDispatch::IntegrationTest
  test "US-08 0.1 manager sees every account with private identity and stored role" do
    users(:unlinked_member).update!(active: false)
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
    user = users(:unlinked_member)
    original = user.attributes.slice("email", "first_name", "google_uid", "public_test_account", "active")
    %w[manager member].each do |role|
      patch user_path(user), params: { user: { role: role, active: false, email: "replacement@example.com", first_name: "Replacement", google_uid: "replacement", public_test_account: true } }
      assert_redirected_to users_path
      assert_equal "User role updated.", flash[:notice]
      assert_equal role, user.reload.role
      assert_equal original, user.attributes.slice(*original.keys)
    end
    # Sprint 3 US-08: the retired roles are rejected like any unknown role.
    %w[administrator alumni_student isa_member].each do |role|
      patch user_path(user), params: { user: { role: role } }
      assert_response :unprocessable_entity
      assert_equal "member", user.reload.role
      assert_select '[role="alert"]', text: /Role/
    end
  end

  test "US-08 0.3 existing sessions and next sign in use the changed role" do
    user = users(:unlinked_member)
    member_session = open_session
    member_session.sign_in_as(user)
    sign_in_as(users(:manager))
    patch user_path(user), params: { user: { role: "manager" } }
    member_session.get users_path
    member_session.assert_response :success
    patch user_path(user), params: { user: { role: "member" } }
    member_session.get users_path
    member_session.assert_response :forbidden
    member_session.sign_in_as(user.reload)
    member_session.get users_path
    member_session.assert_response :forbidden
  end

  test "US-08 0.4 last manager cannot demote or deactivate self" do
    manager = users(:manager)
    sign_in_as(manager)
    patch user_path(manager), params: { user: { role: "member" } }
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
    users(:unlinked_member).update!(role: "manager")
    sign_in_as(manager)
    patch user_path(manager), params: { user: { role: "member" } }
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
    user = users(:member)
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
    assert_match(/deactivated.*Contact ISA/, member_session.flash[:alert])
    assert_nil member_session.session[:user_id]
    patch reactivate_user_path(user), params: { user: { role: "manager" } }
    assert_redirected_to users_path
    assert_equal "User reactivated.", flash[:notice]
    assert_equal "member", user.reload.role
    member_session.sign_in_as(user)
    member_session.assert_redirected_to alumni_path
    member_session.get edit_alumnus_path(alumni(:amir))
    member_session.assert_response :success
    member_session.get users_path
    member_session.assert_response :forbidden
  end

  test "US-08 0.5 0.7 verified inactive identity cannot reopen or submit requests but another account can" do
    previous_public_testing = Rails.configuration.x.public_manager_testing
    Rails.configuration.x.public_manager_testing = false
    begin
      user = users(:member)
      user.update!(active: false)
      sign_in_as(user)
      assert_redirected_to login_path
      assert_match(/deactivated.*Contact ISA/, flash[:alert])
      assert_nil session[:access_request_identity]

      assert_no_difference "AccessRequest.count" do
        get new_access_request_path
        assert_redirected_to login_path
        assert_match(/Contact ISA/, flash[:alert])
        follow_redirect!
        assert_select "form[action=?]", access_requests_path, count: 0
        post access_requests_path, params: { access_request: { name: "Amir Alum", graduation_year: 2024 } }
        assert_redirected_to login_path
        assert_match(/Contact ISA/, flash[:alert])
      end

      sign_in_as(users(:unlinked_member))
      assert_redirected_to alumni_path
      assert_nil session[:access_request_denial]
    ensure
      Rails.configuration.x.public_manager_testing = previous_public_testing
    end
  end

  test "US-08 0.8 other roles cannot list or directly mutate users" do
    %i[member unlinked_member].each do |role|
      sign_in_as(users(role))
      get alumni_path
      assert_select "nav a[href=?]", users_path, count: 0
      get users_path
      assert_response :forbidden
      assert_select "h1", text: "Not permitted"
      assert_select "select#language-select"
      user = users(:manager)
      original = user.attributes
      patch user_path(user), params: { user: { role: "member" } }
      assert_response :forbidden
      patch deactivate_user_path(user)
      assert_response :forbidden
      patch reactivate_user_path(user)
      assert_response :forbidden
      assert_equal original, user.reload.attributes
    end
  end

  test "inactive account messages require the verified bound Google identity" do
    user = users(:unlinked_member)
    user.update!(active: false, google_uid: "original-google")
    [
      google_auth_for(user, uid: "replacement-google"),
      google_auth_for(user, uid: "original-google", extra: { raw_info: { verified_email: false } })
    ].each do |auth|
      OmniAuth.config.mock_auth[:google_oauth2] = auth
      get "/auth/google_oauth2/callback"
      assert_redirected_to login_path
      assert_nil session[:user_id]
      assert_no_match(/Contact ISA/, flash[:alert])
      assert_nil session[:access_request_denial]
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
    patch user_path(users(:manager)), params: { user: { role: "member" } }
    assert_redirected_to login_path
    patch deactivate_user_path(users(:manager))
    assert_redirected_to login_path
    patch reactivate_user_path(users(:manager))
    assert_redirected_to login_path
  end

  test "Sprint 3 US-08 managers can choose only manager or member" do
    sign_in_as(users(:manager))
    get users_path
    assert_select "#user_#{users(:unlinked_member).id} select option", count: 2
    assert_select "option[value=?]", "manager"
    assert_select "option[value=?]", "member"
    assert_select "option[value=?]", "alumni_student", count: 0
    assert_select "option[value=?]", "isa_member", count: 0
  end

  test "Sprint 3 US-24 removed record ends the member session and shows the contact ISA message" do
    user = users(:member)
    member_session = open_session
    member_session.sign_in_as(user)
    member_session.assert_redirected_to alumni_path

    sign_in_as(users(:manager))
    delete alumnus_path(alumni(:amir))
    assert_redirected_to alumni_path
    assert_match(/can no longer sign in until it is restored/, flash[:notice])
    get users_path
    assert_select "#user_#{user.id} td", text: "No access (alumni record removed)"

    member_session.get alumni_path
    member_session.assert_redirected_to login_path
    member_session.sign_in_as(user)
    member_session.assert_redirected_to login_path
    assert_equal "This account has been deactivated because its alumni record was removed. Contact ISA to be let back in.",
                 member_session.flash[:alert]
    assert_nil member_session.session[:user_id]

    patch restore_alumnus_path(alumni(:amir))
    assert_match(/can sign in again/, flash[:notice])
    member_session.sign_in_as(user)
    member_session.assert_redirected_to alumni_path
    get users_path
    assert_select "#user_#{user.id} td", text: "Active"
  end

  test "Sprint 3 US-24 removed member is not offered a new access request" do
    user = users(:member)
    alumni(:amir).remove!(by: users(:manager))
    assert_no_difference "AccessRequest.count" do
      sign_in_as(user)
      get new_access_request_path
      post access_requests_path, params: { access_request: { name: "Amir Alum", graduation_year: 2024 } }
    end
    assert_nil session[:user_id]
  end

  test "Sprint 3 US-24 a manager cannot remove their own record from the record page" do
    manager = users(:manager)
    users(:unlinked_member).update!(role: "manager")
    alumni(:name_only).update!(user: manager)
    sign_in_as(manager)
    delete alumnus_path(alumni(:name_only))
    assert_redirected_to alumnus_path(alumni(:name_only))
    assert_match(/your own record/, flash[:alert])
    assert_not alumni(:name_only).reload.removed?
    assert_equal manager.id, session[:user_id]
  end
end
