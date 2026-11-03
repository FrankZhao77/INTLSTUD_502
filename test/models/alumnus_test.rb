# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

require "test_helper"

class AlumnusTest < ActiveSupport::TestCase
  def build_alumnus(**attrs)
    Alumnus.new({ first_name: "Only", last_name: "Name",
                  created_by_user: users(:manager), updated_by_user: users(:manager) }.merge(attrs))
  end

  test "can be saved with only a name" do
    assert build_alumnus.save
  end

  test "requires a creating and updating user" do
    alumnus = build_alumnus(created_by_user: nil, updated_by_user: nil)
    assert_not alumnus.valid?
    assert_includes alumnus.errors.attribute_names, :created_by_user
    assert_includes alumnus.errors.attribute_names, :updated_by_user
  end

  test "requires first name but not last name" do
    alumnus = Alumnus.new
    assert_not alumnus.valid?
    assert_includes alumnus.errors.attribute_names, :first_name
    assert_not_includes alumnus.errors.attribute_names, :last_name
  end

  test "single names persist without a fabricated surname" do
    [ nil, "", " " ].each do |surname|
      alumnus = build_alumnus(last_name: surname)
      alumnus.save!
      assert_equal "", alumnus.reload.last_name
      assert_equal "Only", alumnus.full_name
    end
  end

  test "rejects an out-of-range graduation year" do
    assert_not build_alumnus(graduation_year: 1850).valid?
  end

  test "a user account links to at most one alumni record" do
    duplicate = build_alumnus(user: users(:member))
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:user_id], "has already been taken"
  end

  test "holds several ISA positions" do
    assert_equal %w[President Treasurer], alumni(:amir).alumni_positions.order(:title).pluck(:title)
  end

  test "records who created and last updated it" do
    assert_equal users(:manager), alumni(:amir).created_by_user
    assert_equal users(:manager), alumni(:amir).updated_by_user
  end

  test "alphabetical orders by last then first name" do
    assert_equal [ alumni(:amir), alumni(:name_only) ], Alumnus.alphabetical.to_a
  end

  test "physically destroying an alumnus removes its contacts and positions" do
    alumnus = alumni(:amir)
    assert_difference [ "ContactMethod.count", "AlumniPosition.count" ], -2 do
      alumnus.destroy
    end
  end

  test "US-07 AC 0.5 search and active scopes exclude removed records until restored" do
    alumnus = alumni(:amir)
    assert_includes Alumnus.active, alumnus
    assert_not_includes Alumnus.removed, alumnus
    assert_includes Alumnus.search_by_name("Amir"), alumnus

    alumnus.remove!(by: users(:manager))

    assert_not_includes Alumnus.active, alumnus
    assert_includes Alumnus.removed, alumnus
    assert_empty Alumnus.search_by_name("Amir")
    assert_not_includes Alumnus.search_by_name(""), alumnus
    assert_includes Alumnus.search_by_name(""), alumni(:name_only)

    alumnus.restore!(by: users(:manager))

    assert_includes Alumnus.active, alumnus
    assert_not_includes Alumnus.removed, alumnus
    assert_includes Alumnus.search_by_name("Amir"), alumnus
  end

  test "US-07 AC 0.9 removal and restoration preserve all information and record their actors" do
    alumnus = alumni(:amir)
    alumnus.update!(updated_by_user: users(:member))
    restorer = users(:unlinked_member)
    restorer.update!(role: "manager")
    original = alumnus.attributes.except("deleted_at", "deleted_by_user_id", "updated_by_user_id", "updated_at")
    contacts = alumnus.contact_methods.order(:id).map(&:attributes)
    positions = alumnus.alumni_positions.order(:id).map(&:attributes)

    freeze_time do
      assert_no_difference [ "Alumnus.count", "ContactMethod.count", "AlumniPosition.count", "User.count" ] do
        alumnus.remove!(by: users(:manager))
      end

      alumnus.reload
      assert alumnus.removed?
      assert_equal Time.current, alumnus.deleted_at
      assert_equal users(:manager), alumnus.deleted_by_user
      assert_equal users(:manager), alumnus.updated_by_user
      assert_equal original, alumnus.attributes.except("deleted_at", "deleted_by_user_id", "updated_by_user_id", "updated_at")
      assert_equal contacts, alumnus.contact_methods.order(:id).map(&:attributes)
      assert_equal positions, alumnus.alumni_positions.order(:id).map(&:attributes)
    end

    assert_no_difference [ "Alumnus.count", "ContactMethod.count", "AlumniPosition.count", "User.count" ] do
      alumnus.restore!(by: restorer)
    end

    alumnus.reload
    assert_not alumnus.removed?
    assert_nil alumnus.deleted_at
    assert_nil alumnus.deleted_by_user_id
    assert_nil alumnus.deleted_by_user
    assert_equal restorer, alumnus.updated_by_user
    assert_equal original, alumnus.attributes.except("deleted_at", "deleted_by_user_id", "updated_by_user_id", "updated_at")
    assert_equal contacts, alumnus.contact_methods.order(:id).map(&:attributes)
    assert_equal positions, alumnus.alumni_positions.order(:id).map(&:attributes)
    assert_includes Alumnus.active, alumnus
  end

  test "deleting a linked user keeps the alumni record" do
    users(:member).destroy
    assert_nil alumni(:amir).reload.user_id
  end

  test "a user who created alumni records cannot be deleted" do
    manager = users(:manager)
    assert_not manager.destroy
    assert User.exists?(manager.id)
  end

  test "US04 AC2 clearing a persisted contact deletes only that contact" do
    alumnus = alumni(:amir)
    email = contact_methods(:amir_email)
    phone = contact_methods(:amir_phone)
    alumnus.assign_attributes(contact_methods_attributes: [
      { id: email.id, contact_type: "email", contact_value: " " }
    ])

    assert_difference "ContactMethod.count", -1 do
      assert alumnus.save, alumnus.errors.full_messages.join(", ")
    end
    assert_not ContactMethod.exists?(email.id)
    assert_equal "979-555-0100", phone.reload.contact_value
  end

  test "US04 AC3 invalid nested update rolls back contact clearing and audit changes" do
    alumnus = alumni(:amir)
    original = alumnus.attributes
    email = contact_methods(:amir_email)
    alumnus.assign_attributes(
      updated_by_user: users(:unlinked_member),
      contact_methods_attributes: [
        { id: email.id, contact_value: "" },
        { contact_type: "email", contact_value: "invalid-email" }
      ]
    )

    assert_no_difference "ContactMethod.count" do
      assert_not alumnus.save
    end
    assert_equal "amir@example.com", email.reload.contact_value
    assert_equal original, alumnus.reload.attributes
  end

  test "nested identical title and start years both persist with distinct end years" do
    [ nil, 2025 ].each do |start_year|
      term = { title: "President", start_year: start_year }
      alumnus = build_alumnus(alumni_positions_attributes: [
        term.merge(end_year: 2026), term.merge(end_year: 2027)
      ])

      assert_difference "AlumniPosition.count", 2 do
        assert alumnus.save, alumnus.errors.full_messages.join(", ")
      end
      positions = alumnus.reload.alumni_positions.order(:id)
      assert_equal [ [ "President", start_year, 2026 ], [ "President", start_year, 2027 ] ],
        positions.pluck(:title, :start_year, :end_year)
      assert_equal 2, positions.pluck(:id).uniq.size
    end
  end

  test "US04 AC4 destroying a pending duplicate leaves the surviving term valid" do
    term = { title: "President", start_year: 2025 }
    alumnus = build_alumnus(alumni_positions_attributes: [ term, term ])
    alumnus.alumni_positions.last.mark_for_destruction

    assert_difference "AlumniPosition.count", 1 do
      assert alumnus.save, alumnus.errors.full_messages.join(", ")
    end
    assert_equal [ [ "President", 2025 ] ],
      alumnus.reload.alumni_positions.pluck(:title, :start_year)
  end

  test "Sprint 3 US-08 editing policy grants managers and the linked member only" do
    record = alumni(:amir)
    assert record.editable_by?(users(:manager))
    assert record.editable_by?(users(:member))
    assert_not alumni(:name_only).editable_by?(users(:member))
    assert_not record.editable_by?(users(:unlinked_member))
    assert_not record.editable_by?(nil)
    record.user = users(:unlinked_member)
    assert record.editable_by?(users(:unlinked_member))
    assert_not record.editable_by?(users(:member))
    record.user = nil
    assert_not record.editable_by?(users(:member))
  end

  test "removed records remain editable by managers but not by their linked member" do
    record = alumni(:amir)
    record.remove!(by: users(:manager))

    assert record.editable_by?(users(:manager))
    assert_not record.editable_by?(users(:member))
    assert_not record.editable_by?(users(:unlinked_member))
    assert_not record.editable_by?(nil)
    record.user = users(:unlinked_member)
    assert_not record.editable_by?(users(:unlinked_member))
    record.user = nil
    assert_not record.editable_by?(users(:member))

    record.reload.restore!(by: users(:manager))
    assert record.editable_by?(users(:member))
  end

  test "Sprint 3 US-24 removing a record blocks its linked member from signing in and restoring allows it" do
    record = alumni(:amir)
    member = users(:member)
    assert member.login_allowed?
    assert_includes User.with_access, member

    record.remove!(by: users(:manager))
    assert_not member.reload.login_allowed?
    assert member.record_removed?
    assert_not_includes User.with_access, member
    assert_nil User.from_google(email: member.email, uid: "removed-google")

    record.reload.restore!(by: users(:manager))
    assert member.reload.login_allowed?
    assert_equal member, User.from_google(email: member.email, uid: "removed-google")
  end

  test "Sprint 3 US-24 removing an unlinked record affects no account" do
    assert_no_changes -> { User.with_access.count } do
      alumni(:name_only).remove!(by: users(:manager))
    end
  end

  test "Sprint 3 US-24 a manager cannot remove their own record" do
    record = alumni(:name_only)
    record.update!(user: users(:manager))
    users(:unlinked_member).update!(role: "manager")
    error = assert_raises(Alumnus::RemovalError) { record.remove!(by: users(:manager)) }
    assert_match(/your own record/, error.message)
    assert_not record.reload.removed?
  end

  test "Sprint 3 US-24 the last manager who can sign in cannot lose access through record removal" do
    record = alumni(:name_only)
    second_manager = users(:unlinked_member)
    second_manager.update!(role: "manager")
    record.update!(user: users(:manager))

    second_manager.update!(active: false)
    error = assert_raises(Alumnus::RemovalError) { record.remove!(by: second_manager) }
    assert_match(/last manager/, error.message)
    assert_not record.reload.removed?

    second_manager.update!(active: true)
    record.remove!(by: second_manager)
    assert record.reload.removed?
    assert_not users(:manager).reload.login_allowed?
  end

  test "Sprint 3 US-24 a manager whose record is removed does not count toward the last-manager safeguard" do
    second_manager = users(:unlinked_member)
    second_manager.update!(role: "manager")
    alumni(:name_only).update!(user: second_manager)
    alumni(:name_only).remove!(by: users(:manager))

    manager = users(:manager)
    assert_not manager.update_access(role: "member")
    assert_includes manager.errors[:base], "The last active manager cannot be demoted or deactivated."
  end
end
