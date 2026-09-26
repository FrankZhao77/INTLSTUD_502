require "test_helper"

class UserTest < ActiveSupport::TestCase
  def build_user(**attrs)
    User.new({ first_name: "Test", last_name: "User", email: "test@example.com", password: "password" }.merge(attrs))
  end

  test "valid with required attributes and defaults to isa_member" do
    user = build_user
    assert user.valid?
    assert user.isa_member?
    assert user.active?
  end

  test "requires names, email and password" do
    user = User.new
    assert_not user.valid?
    assert_includes user.errors.attribute_names, :first_name
    assert_includes user.errors.attribute_names, :last_name
    assert_includes user.errors.attribute_names, :email
    assert_includes user.errors.attribute_names, :password
  end

  test "rejects an invalid email" do
    assert_not build_user(email: "john@").valid?
  end

  test "normalizes email and enforces case-insensitive uniqueness" do
    user = build_user(email: "  MANAGER@Example.com ")
    assert_equal "manager@example.com", user.email
    assert_not user.valid?
    assert_includes user.errors[:email], "has already been taken"
  end

  test "rejects an unknown role" do
    user = build_user(role: "admin")
    assert_not user.valid?
    assert_includes user.errors.attribute_names, :role
  end

  test "database rejects an unknown role" do
    assert_raises(ActiveRecord::StatementInvalid) do
      users(:isa_member).update_column(:role, "admin")
    end
  end

  test "authenticates with the correct password only" do
    assert users(:manager).authenticate("password")
    assert_not users(:manager).authenticate("wrong")
  end

  test "links to its alumni record" do
    assert_equal alumni(:amir), users(:alumni_student).alumnus
  end
end
