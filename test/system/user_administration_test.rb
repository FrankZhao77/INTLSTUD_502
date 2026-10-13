require "application_system_test_case"

class UserAdministrationSystemTest < ApplicationSystemTestCase
  test "US-08 manager changes roles deactivates and reactivates from Users" do
    user = users(:isa_member)
    mock_google_auth(users(:manager))
    visit login_path
    click_button "Sign in with Google"
    click_link "Users"
    assert_selector "h1", text: "Users"
    within "#user_#{user.id}" do
      assert_text "#{user.first_name} #{user.last_name}"
      assert_text user.email
      select "Alumni student", from: "Role"
      click_button "Save"
    end
    assert_text "User role updated."
    assert_equal "alumni_student", user.reload.role
    within "#user_#{user.id}" do
      assert_text "Alumni student"
      click_button "Deactivate"
    end
    assert_text "User deactivated."
    within "#user_#{user.id}" do
      assert_text "Inactive"
      assert_no_button "Deactivate"
      click_button "Reactivate"
    end
    assert_text "User reactivated."
    within "#user_#{user.id}" do
      assert_text "Active"
      assert_select "Role", selected: "Alumni student"
      assert_button "Deactivate"
    end
    assert user.reload.active?
    assert_equal "alumni_student", user.role

    within "#user_#{users(:manager).id}" do
      select "ISA member", from: "Role"
      click_button "Save"
    end
    assert_text "The last active manager cannot be demoted or deactivated."
    assert_equal "manager", users(:manager).reload.role
  end
end
