# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

require "test_helper"

class UserTest < ActiveSupport::TestCase
  def build_user(**attrs)
    User.new({ first_name: "Test", last_name: "User", email: "test@example.com", password: "password" }.merge(attrs))
  end

  test "valid with required attributes and defaults to member" do
    user = build_user
    assert user.valid?
    assert user.member?
    assert user.active?
  end

  test "requires first name and email but permits passwordless registration" do
    user = User.new
    assert_not user.valid?
    assert_includes user.errors.attribute_names, :first_name
    assert_not_includes user.errors.attribute_names, :last_name
    assert_includes user.errors.attribute_names, :email
    assert_not_includes user.errors.attribute_names, :password
  end

  test "single names save absent surnames as empty strings" do
    [ nil, "", " " ].each_with_index do |surname, index|
      user = build_user(last_name: surname, email: "single#{index}@example.com")
      user.save!
      assert_equal "", user.reload.last_name
      assert_equal "Test", user.full_name
    end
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
      users(:unlinked_member).update_column(:role, "admin")
    end
  end

  test "authenticates with the correct password only" do
    assert users(:manager).authenticate("password")
    assert_not users(:manager).authenticate("wrong")
  end

  test "links to its alumni record" do
    assert_equal alumni(:amir), users(:member).alumnus
  end

  test "Google binds a registered account without changing names role or password" do
    user = users(:manager)
    preserved = user.attributes.slice("first_name", "last_name", "role", "password_digest")
    assert_equal user, User.from_google(email: "  MANAGER@EXAMPLE.COM ", uid: "registered-google")
    assert_equal "registered-google", user.reload.google_uid
    assert_equal preserved, user.attributes.slice(*preserved.keys)
    assert user.authenticate("password")
    assert_equal user, User.from_google(email: user.email, uid: "registered-google")
  end

  test "Google rejects unknown inactive blank and changed identities without registering anyone" do
    user = users(:unlinked_member)
    assert_no_difference "User.count" do
      assert_nil User.from_google(email: "unknown@example.com", uid: "unknown")
      assert_nil User.from_google(email: user.email, uid: " ")
      assert_nil User.from_google(email: nil, uid: "unknown")
    end
    user.update!(active: false)
    assert_nil User.from_google(email: user.email, uid: "inactive")
    assert_nil user.reload.google_uid
    user.update!(active: true, google_uid: "original")
    assert_nil User.from_google(email: user.email, uid: "replacement")
    assert_equal "original", user.reload.google_uid
  end

  test "a Google identity cannot bind to two registered accounts" do
    users(:manager).update!(google_uid: "shared-google")
    user = users(:unlinked_member)
    assert_nil User.from_google(email: user.email, uid: "shared-google")
    assert_nil user.reload.google_uid
  end

  test "a passwordless registered account can sign in with Google" do
    user = build_user(password: nil)
    user.save!
    assert_nil user.password_digest
    assert_equal user, User.from_google(email: user.email, uid: "passwordless-google")
    assert_nil user.reload.password_digest
    assert_not user.authenticate("password")
  end
end
