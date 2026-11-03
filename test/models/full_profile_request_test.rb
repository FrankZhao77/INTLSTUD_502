require "test_helper"

class FullProfileRequestTest < ActiveSupport::TestCase
  def submission(**attributes)
    AccessRequest.create!({ name: "Taylor Example", email: "full-request@example.com", google_uid: "full-request-google",
      graduation_year: 2026, country: "Chile", profession: "Engineer", phone: "+56 12345",
      positions: [ { "title" => "President", "start_year" => "2024", "end_year" => "2025" },
                   { "title" => "Volunteer", "start_year" => "2026", "end_year" => "" } ] }.merge(attributes))
  end

  def candidate(**attributes)
    Alumnus.create!({ first_name: "Taylor", last_name: "Example", created_by_user: users(:manager), updated_by_user: users(:manager) }.merge(attributes))
  end

  test "US-14 0.9 US-15 0.8 approval transfers full submission and records the account atomically" do
    request = submission
    assert_difference [ "User.count", "Alumnus.count" ], 1 do
      request.decide!(manager: users(:manager), decision: "approved")
    end
    profile = request.reload.user.alumnus
    assert_equal [ "Chile", "Engineer", 2026 ], [ profile.nationality, profile.profession, profile.graduation_year ]
    assert_equal [ request.email, request.phone ].sort, profile.contact_methods.pluck(:contact_value).sort
    assert_equal [ "President", "Volunteer" ], profile.alumni_positions.order(:id).pluck(:title)
    assert_equal 2026, profile.alumni_positions.find_by!(title: "Volunteer").start_year
    assert_equal "keep_separate", request.approval_choice
    assert_nil request.linked_alumnus_id
  end

  test "US-14 0.9 approval preserves repeated submitted positions as separate history entries" do
    request = submission(positions: [
      { "title" => "Volunteer", "start_year" => 2024, "end_year" => 2025 },
      { "title" => "Volunteer", "start_year" => 2024, "end_year" => 2026 },
      { "title" => "Volunteer", "start_year" => 2027 },
      { "title" => "Volunteer", "start_year" => 2020, "end_year" => 2023 }
    ])
    request.decide!(manager: users(:manager), decision: "approved")
    assert_equal [
      [ "Volunteer", 2024, 2025 ], [ "Volunteer", 2024, 2026 ],
      [ "Volunteer", 2027, nil ], [ "Volunteer", 2020, 2023 ]
    ], request.reload.user.alumnus.alumni_positions.order(:id).pluck(:title, :start_year, :end_year)
  end

  test "US-15 0.9 matches normalized full name OR trimmed case insensitive email and excludes linked removed records" do
    by_name = candidate(first_name: " TAYLOR ", last_name: "  Example ")
    by_email = candidate(first_name: "Different")
    candidate(user: users(:unlinked_member))
    candidate(deleted_at: Time.current)
    contact = by_email.contact_methods.create!(contact_type: "email", contact_value: "FULL-REQUEST@EXAMPLE.COM")
    contact.update_column(:contact_value, " FULL-REQUEST@EXAMPLE.COM ")
    assert_equal [ by_name.id, by_email.id ].sort, submission.matching_alumni.pluck(:id).sort
  end

  test "US-15 0.9 matches require explicit decision and keep separate permits duplicate names" do
    existing = candidate
    request = submission
    assert_no_difference [ "User.count", "Alumnus.count" ] do
      assert_raises(AccessRequest::DecisionError) { request.decide!(manager: users(:manager), decision: "approved") }
    end
    assert request.reload.pending?
    assert_difference "Alumnus.count", 1 do
      request.decide!(manager: users(:manager), decision: "approved", approval_choice: "keep_separate")
    end
    assert_nil existing.reload.user_id
    assert_equal "keep_separate", request.reload.approval_choice
  end

  test "US-15 0.9 link fills blanks without overwriting populated scalar contacts or position terms" do
    existing = candidate(nationality: "Peru", graduation_year: 2020)
    existing.contact_methods.create!(contact_type: "email", contact_value: "existing@example.com")
    incomplete_term = existing.alumni_positions.create!(title: "President", start_year: 2024, end_year: nil)
    preserved_term = existing.alumni_positions.create!(title: "Volunteer", start_year: 2020, end_year: 2023)
    original_creator = existing.created_by_user_id
    request = submission(positions: [
      { "title" => " president ", "start_year" => "2024", "end_year" => "2025" },
      { "title" => "President", "start_year" => "2024", "end_year" => "2026" },
      { "title" => "VOLUNTEER", "start_year" => "2020", "end_year" => "2026" }
    ])
    assert_no_difference "Alumnus.count" do
      request.decide!(manager: users(:manager), decision: "approved", approval_choice: "link", linked_alumnus_id: existing.id)
    end
    existing.reload
    assert_equal existing, request.reload.linked_alumnus
    assert_equal existing, request.user.alumnus
    assert_equal "link", request.approval_choice
    assert_equal [ "Peru", 2020, "Engineer" ], [ existing.nationality, existing.graduation_year, existing.profession ]
    assert_equal original_creator, existing.created_by_user_id
    assert_equal [ "existing@example.com", request.phone ].sort, existing.contact_methods.pluck(:contact_value).sort
    assert_equal 3, existing.alumni_positions.count
    assert_equal 2025, incomplete_term.reload.end_year
    assert_equal [ 2025, 2026 ], existing.alumni_positions.where("lower(title) = ?", "president").order(:end_year).pluck(:end_year)
    assert_equal 2023, preserved_term.reload.end_year
  end

  test "US-15 0.9 stale removed claimed unrelated and absent link selections are refused without account creation" do
    existing = candidate
    request = submission
    [ nil, alumni(:amir).id, -1 ].each do |id|
      assert_raises(AccessRequest::DecisionError) { request.decide!(manager: users(:manager), decision: "approved", approval_choice: "link", linked_alumnus_id: id) }
    end
    existing.update!(deleted_at: Time.current)
    assert_raises(AccessRequest::DecisionError) { request.decide!(manager: users(:manager), decision: "approved", approval_choice: "link", linked_alumnus_id: existing.id) }
    existing.update!(deleted_at: nil, user: users(:unlinked_member))
    assert_raises(AccessRequest::DecisionError) { request.decide!(manager: users(:manager), decision: "approved", approval_choice: "link", linked_alumnus_id: existing.id) }
    assert_nil User.find_by(email: request.email)
    assert request.reload.pending?
  end

  test "new and changed request positions require starts and reject malformed terms" do
    request = submission
    [ [ { "title" => "A", "end_year" => "2025" } ], [ { "title" => "A" } ],
      {}, [ "invalid" ], [ { "title" => "A", "admin" => true } ],
      [ { "title" => "A", "start_year" => "2025", "end_year" => "2024" } ],
      [ { "title" => "", "end_year" => "2024" } ],
      [ { "title" => "A", "end_year" => "invalid" } ] ].each do |positions|
      request.positions = positions
      assert_not request.valid?
      assert request.errors[:positions].any?
    end
  end

  test "US-15 0.9 failed final decision rolls back link contact and position changes" do
    existing = candidate
    term = existing.alumni_positions.create!(title: "President", start_year: 2024)
    request = submission
    reject_decision = -> { errors.add(:base, "Decision cannot be saved") if approved? }
    AccessRequest.set_callback(:validation, :before, reject_decision)
    begin
      assert_no_difference [ "User.count", "ContactMethod.count", "AlumniPosition.count" ] do
        assert_raises ActiveRecord::RecordInvalid do
          request.decide!(manager: users(:manager), decision: "approved", approval_choice: "link", linked_alumnus_id: existing.id)
        end
      end
      assert_nil existing.reload.user_id
      assert_nil existing.profession
      assert_nil term.reload.end_year
      assert request.reload.pending?
      assert_nil request.user_id
      assert_nil request.linked_alumnus_id
    ensure
      AccessRequest.skip_callback(:validation, :before, reject_decision)
    end
  end

  test "unchanged stored yearless submissions approve without inventing years" do
    request = submission
    legacy = [ { "title" => "Legacy" }, { "title" => "Legacy", "end_year" => "2023" } ]
    request.update_columns(positions: legacy)
    request.reload.decide!(manager: users(:manager), decision: "approved")
    assert_equal legacy, request.reload.positions
    assert_equal [ [ "Legacy", nil, nil ], [ "Legacy", nil, 2023 ] ],
      request.user.alumnus.alumni_positions.order(:id).pluck(:title, :start_year, :end_year)
  end

  test "unchanged stored yearless submissions reject without creating profile history" do
    request = submission
    legacy = [ { "title" => "Legacy", "end_year" => "2023" } ]
    request.update_columns(positions: legacy)
    assert_no_difference [ "User.count", "Alumnus.count", "AlumniPosition.count" ] do
      request.reload.decide!(manager: users(:manager), decision: "rejected")
    end
    assert request.reload.rejected?
    assert_equal legacy, request.positions
  end

  test "linking an unchanged stored submission transfers legacy terms and preserves existing history" do
    existing = candidate
    preserved = insert_legacy_position(existing, title: "Existing", end_year: 2010)
    request = submission
    legacy = [ { "title" => "Legacy" }, { "title" => "Legacy", "end_year" => "2023" } ]
    request.update_columns(positions: legacy)
    assert_no_difference "Alumnus.count" do
      request.reload.decide!(manager: users(:manager), decision: "approved",
        approval_choice: "link", linked_alumnus_id: existing.id)
    end
    assert_equal existing, request.reload.user.alumnus
    assert_equal [ [ "Existing", nil, 2010 ], [ "Legacy", nil, nil ], [ "Legacy", nil, 2023 ] ],
      existing.alumni_positions.order(:id).pluck(:title, :start_year, :end_year)
    assert_nil preserved.reload.start_year
  end

  test "changing stored yearless positions cannot use the legacy decision exemption" do
    request = submission
    request.update_columns(positions: [ { "title" => "Legacy" } ])
    request.reload.positions = [ { "title" => "Changed legacy" } ]
    assert_not request.valid?
    assert request.errors[:positions].any?
    assert_no_difference [ "User.count", "Alumnus.count", "AlumniPosition.count" ] do
      assert_not request.save
    end
    assert request.reload.pending?
    assert_equal [ { "title" => "Legacy" } ], request.positions
  end
end
