require "test_helper"

class UserAccessTest < ActiveSupport::TestCase
  test "preview roles are guarded and never applied to other loaded accounts" do
    previous = Rails.configuration.x.public_manager_testing
    user = users(:isa_member)
    user.public_testing_role = "manager"
    Rails.configuration.x.public_manager_testing = false
    assert_not user.manager?
    Rails.configuration.x.public_manager_testing = true
    assert user.manager?
    assert_equal "isa_member", User.find(user.id).effective_role
    user.public_testing_role = "invalid"
    assert user.isa_member?
  ensure
    Rails.configuration.x.public_manager_testing = previous
  end

  test "last approved manager is protected regardless of either accounts preview" do
    previous = Rails.configuration.x.public_manager_testing
    Rails.configuration.x.public_manager_testing = true
    other = users(:isa_member)
    other.update!(public_test_account: true, role: "manager")
    other.public_testing_role = "manager"
    manager = users(:manager)
    manager.public_testing_role = "isa_member"
    assert_not manager.update_access(role: "isa_member")
    assert_not manager.update_access(active: false)
    assert_equal "manager", manager.reload.role
    assert manager.active?
  ensure
    Rails.configuration.x.public_manager_testing = previous
  end

  test "last approved active manager remains active and manager" do
    manager = users(:manager)
    assert_not manager.update_access(role: "isa_member")
    assert_includes manager.errors[:base], "The last active manager cannot be demoted or deactivated."
    assert_equal "manager", manager.reload.role
    assert_not manager.update_access(active: false)
    assert manager.reload.active?
  end

  test "inactive and unapproved stored managers do not satisfy the safeguard" do
    users(:alumni_student).update!(role: "manager", active: false)
    users(:isa_member).update!(role: "manager", public_test_account: true)
    manager = users(:manager)
    assert_not manager.update_access(role: "alumni_student")
    assert_not manager.update_access(active: false)
    assert_equal "manager", manager.reload.role
    assert manager.active?
  end

  test "two active managers allow changes and reactivation retains previous role" do
    manager = users(:manager)
    second = users(:isa_member)
    assert second.update_access(role: "manager")
    assert manager.update_access(active: false)
    assert_equal "manager", manager.reload.role
    assert manager.update_access(active: true)
    assert_equal "manager", manager.reload.role
    assert second.update_access(role: "alumni_student")
    assert_not manager.update_access(active: false)
  end

  test "invalid roles fail enum validation and do not change stored access" do
    user = users(:isa_member)
    assert_not user.update_access(role: "admin")
    assert_includes user.errors.attribute_names, :role
    assert_equal "isa_member", user.reload.role
    assert user.active?
  end

  test "stale instances cannot remove a manager promoted after they were loaded" do
    stale = users(:isa_member)
    assert User.find(stale.id).update_access(role: "manager")
    assert users(:manager).update_access(role: "alumni_student")
    assert_not stale.update_access(active: false)
    assert stale.reload.active?
    assert_equal "manager", stale.role
  end
end
