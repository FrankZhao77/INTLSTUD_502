require "test_helper"

class AccessRequestTest < ActiveSupport::TestCase
  def request_attributes
    { email: "applicant@example.com", google_uid: "applicant-google", name: "Taylor Example",
      requested_role: "alumni_student", graduation_year: 2026 }
  end

  test "normalizes identity and permits only one pending email while retaining decision history" do
    request = AccessRequest.create!(request_attributes.merge(email: " APPLICANT@EXAMPLE.COM "))
    duplicate = AccessRequest.new(request_attributes)
    assert_equal "applicant@example.com", request.email
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:email], "has already been taken"
    request.decide!(manager: users(:manager), decision: "rejected")
    assert duplicate.save
  end

  test "database rejects duplicate pending requests even when validation is bypassed" do
    AccessRequest.create!(request_attributes)
    assert_raises ActiveRecord::RecordNotUnique do
      AccessRequest.transaction(requires_new: true) do
        AccessRequest.new(request_attributes).save!(validate: false)
      end
    end
  end

  test "name requires real first and last names without manufactured placeholders" do
    [ "", "  ", "Taylor" ].each do |name|
      request = AccessRequest.new(request_attributes.merge(name: name))
      assert_not request.valid?
      assert request.errors[:name].any?
    end
    request = AccessRequest.create!(request_attributes.merge(name: "  Taylor   de Example "))
    request.decide!(manager: users(:manager), decision: "approved")
    user = User.find_by!(email: request.email)
    assert_equal "Taylor", user.first_name
    assert_equal "de Example", user.last_name
  end

  test "roles statuses and year boundaries are validated with nullable year and uid" do
    request = AccessRequest.new(request_attributes.merge(google_uid: nil, graduation_year: nil))
    assert request.valid?
    [ 1900, 2100 ].each { |year| request.graduation_year = year; assert request.valid? }
    [ 1899, 2101, "2026.5", "invalid" ].each do |year|
      request.graduation_year = year
      assert_not request.valid?
    end
    request.assign_attributes(graduation_year: nil, requested_role: "manager")
    assert_not request.valid?
    request.assign_attributes(requested_role: "isa_member", status: "invalid")
    assert_not request.valid?
  end

  test "database enforces normalized email nonblank name roles years and statuses" do
    [ { email: "UPPER@example.com" }, { email: "" }, { name: " " }, { name: nil },
      { requested_role: "manager" }, { graduation_year: 1899 }, { graduation_year: 2101 }, { status: "other" } ].each do |invalid|
      assert_raises ActiveRecord::StatementInvalid do
        AccessRequest.transaction(requires_new: true) do
          attributes = request_attributes.merge(created_at: Time.current, updated_at: Time.current).merge(invalid)
          connection = AccessRequest.connection
          columns = attributes.keys.map { |key| connection.quote_column_name(key) }.join(", ")
          values = attributes.values.map { |value| connection.quote(value) }.join(", ")
          connection.execute("INSERT INTO access_requests (#{columns}) VALUES (#{values})")
        end
      end
    end
  end

  test "approval creates exactly one active bound account and editable linked alumni record" do
    request = AccessRequest.create!(request_attributes)
    stale_copy = AccessRequest.find(request.id)
    assert_difference [ "User.count", "Alumnus.count" ], 1 do
      request.decide!(manager: users(:manager), decision: "approved")
    end
    user = User.find_by!(email: request.email)
    assert user.active?
    assert_equal "alumni_student", user.role
    assert_equal request.google_uid, user.google_uid
    profile = user.alumnus
    assert_equal 1, Alumnus.where(user_id: user.id).count
    assert_equal "Taylor", profile.first_name
    assert_equal "Example", profile.last_name
    assert_equal 2026, profile.graduation_year
    assert_equal users(:manager), profile.created_by_user
    assert_equal users(:manager), profile.updated_by_user
    assert profile.editable_by?(user)
    assert_equal users(:manager), request.decided_by_user
    assert_not_nil request.decided_at
    assert_no_difference [ "User.count", "Alumnus.count" ] do
      %w[approved rejected].each do |decision|
        assert_raises(AccessRequest::DecisionError) { stale_copy.decide!(manager: users(:manager), decision: decision) }
      end
    end
    assert request.reload.approved?
  end

  test "conflicting existing user rolls back approval and leaves the decision pending" do
    request = AccessRequest.create!(request_attributes.merge(email: users(:isa_member).email))
    assert_no_difference [ "User.count", "Alumnus.count" ] do
      assert_raises ActiveRecord::RecordInvalid do
        request.decide!(manager: users(:manager), decision: "approved")
      end
    end
    assert request.reload.pending?
    assert_nil request.decided_at
    assert_equal "isa_member", users(:isa_member).reload.role
  end

  test "ISA member approval creates an account without an alumni profile" do
    request = AccessRequest.create!(request_attributes.merge(requested_role: "isa_member"))
    assert_no_difference "Alumnus.count" do
      assert_difference "User.count", 1 do
        request.decide!(manager: users(:manager), decision: "approved")
      end
    end
    assert_equal "isa_member", User.find_by!(email: request.email).role
    assert request.reload.approved?
  end

  test "profile persistence failure rolls back the new account and request decision" do
    request = AccessRequest.create!(request_attributes)
    reject_profile = -> { errors.add(:base, "Profile cannot be saved") }
    Alumnus.set_callback(:validation, :before, reject_profile)
    begin
      assert_no_difference [ "User.count", "Alumnus.count" ] do
        assert_raises ActiveRecord::RecordInvalid do
          request.decide!(manager: users(:manager), decision: "approved")
        end
      end
      assert_nil User.find_by(email: request.email)
      assert request.reload.pending?
      assert_nil request.decided_at
      assert_nil request.decided_by_user_id
    ensure
      Alumnus.skip_callback(:validation, :before, reject_profile)
    end
  end

  test "decision persistence failure rolls back both the new account and linked profile" do
    request = AccessRequest.create!(request_attributes)
    reject_decision = -> { errors.add(:base, "Decision cannot be saved") if approved? }
    AccessRequest.set_callback(:validation, :before, reject_decision)
    begin
      assert_no_difference [ "User.count", "Alumnus.count" ] do
        assert_raises ActiveRecord::RecordInvalid do
          request.decide!(manager: users(:manager), decision: "approved")
        end
      end
      assert_nil User.find_by(email: request.email)
      assert request.reload.pending?
      assert_nil request.decided_at
      assert_nil request.decided_by_user_id
    ensure
      AccessRequest.skip_callback(:validation, :before, reject_decision)
    end
  end

  test "self decisions nonmanager decisions and repeat rejections are refused" do
    request = AccessRequest.create!(request_attributes.merge(email: users(:manager).email))
    %w[approved rejected].each do |decision|
      assert_raises(AccessRequest::DecisionError) { request.decide!(manager: users(:manager), decision: decision) }
    end
    request.update!(email: "other@example.com")
    assert_raises(AccessRequest::DecisionError) { request.decide!(manager: users(:isa_member), decision: "approved") }
    assert_raises(AccessRequest::DecisionError) { request.decide!(manager: users(:manager), decision: "invalid") }
    assert_no_difference [ "User.count", "Alumnus.count" ] do
      request.decide!(manager: users(:manager), decision: "rejected")
      assert_raises(AccessRequest::DecisionError) { request.decide!(manager: users(:manager), decision: "approved") }
    end
    assert request.reload.rejected?
  end
end
