require "test_helper"

class UserAccessTest < ActiveSupport::TestCase
  test "last stored active manager remains active and manager" do
    manager = users(:manager)
    assert_not manager.update_access(role: "isa_member")
    assert_includes manager.errors[:base], "The last active manager cannot be demoted or deactivated."
    assert_equal "manager", manager.reload.role
    assert_not manager.update_access(active: false)
    assert manager.reload.active?
  end

  test "inactive managers and public testing effective managers do not satisfy the safeguard" do
    users(:alumni_student).update!(role: "manager", active: false)
    previous = Rails.configuration.x.public_manager_testing
    Rails.configuration.x.public_manager_testing = true
    assert users(:isa_member).manager?
    manager = users(:manager)
    assert_not manager.update_access(role: "alumni_student")
    assert_not manager.update_access(active: false)
    assert_equal "manager", manager.reload.role
    assert manager.active?
  ensure
    Rails.configuration.x.public_manager_testing = previous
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
