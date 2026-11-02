require "test_helper"

class RemovedIdentityTest < ActionDispatch::IntegrationTest
  setup do
    @previous_public_testing = Rails.configuration.x.public_manager_testing
    Rails.configuration.x.public_manager_testing = false
  end

  teardown do
    Rails.configuration.x.public_manager_testing = @previous_public_testing
  end

  test "US-24 0.3 removed legacy identity cannot request access or submit a previously verified form" do
    user = users(:member)
    user.update!(public_test_account: true)
    sign_in_as(user)
    assert_redirected_to new_access_request_path
    assert session[:access_request_identity]

    alumni(:amir).remove!(by: users(:manager))
    assert_no_difference "AccessRequest.count" do
      post access_requests_path, params: { access_request: { name: "Amir Alum", graduation_year: 2024 } }
      assert_redirected_to login_path
      assert_nil session[:access_request_identity]
      sign_in_as(user)
      assert_redirected_to login_path
      assert_match(/removed.*Contact ISA/, flash[:alert])
      assert_nil session[:access_request_identity]
      post access_requests_path, params: { access_request: { name: "Amir Alum", graduation_year: 2024 } }
    end
    assert_nil session[:user_id]
  end

  test "US-24 0.1 0.2 restore preserves independent account deactivation and removal messages protect names" do
    user = users(:member)
    user.update!(active: false)
    profile = alumni(:amir)
    sign_in_as(users(:manager))
    delete alumnus_path(profile)
    assert_redirected_to alumni_path
    assert_match(/linked account can no longer sign in/, flash[:notice])
    assert_not_includes flash[:notice], profile.full_name

    patch restore_alumnus_path(profile)
    assert_redirected_to alumnus_path(profile)
    assert_not profile.reload.removed?
    assert_not user.reload.active?
    assert_not user.login_allowed?
    assert_no_match(/can sign in again/, flash[:notice])
    assert_not_includes flash[:notice], profile.full_name

    sign_in_as(user)
    assert_redirected_to login_path
    assert_nil session[:user_id]
  end
end
