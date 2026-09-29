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

  test "requires first and last name" do
    alumnus = Alumnus.new
    assert_not alumnus.valid?
    assert_includes alumnus.errors.attribute_names, :first_name
    assert_includes alumnus.errors.attribute_names, :last_name
  end

  test "rejects an out-of-range graduation year" do
    assert_not build_alumnus(graduation_year: 1850).valid?
  end

  test "a user account links to at most one alumni record" do
    duplicate = build_alumnus(user: users(:alumni_student))
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:user_id], "has already been taken"
  end

  test "holds several ISA positions" do
    assert_equal %w[President Treasurer], alumni(:amir).isa_positions.order(:title).pluck(:title)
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
    alumnus.update!(updated_by_user: users(:alumni_student))
    restorer = users(:isa_member)
    restorer.update!(role: "manager")
    original = alumnus.attributes.except("deleted_at", "deleted_by_user_id", "updated_by_user_id", "updated_at")
    contacts = alumnus.contact_methods.order(:id).map(&:attributes)
    positions = alumnus.alumni_positions.order(:id).map(&:attributes)

    freeze_time do
      assert_no_difference [ "Alumnus.count", "ContactMethod.count", "AlumniPosition.count", "User.count", "IsaPosition.count" ] do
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

    assert_no_difference [ "Alumnus.count", "ContactMethod.count", "AlumniPosition.count", "User.count", "IsaPosition.count" ] do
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
    users(:alumni_student).destroy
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
      updated_by_user: users(:isa_member),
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

  test "US04 AC4 pending duplicate terms fail before persistence" do
    term = { isa_position_id: isa_positions(:president).id, start_year: 2025 }
    alumnus = build_alumnus(alumni_positions_attributes: [ term, term ])

    assert_no_difference [ "Alumnus.count", "AlumniPosition.count" ] do
      assert_not alumnus.save
    end
    assert alumnus.errors[:alumni_positions].any?
  end

  test "US04 AC4 destroying a pending duplicate leaves the surviving term valid" do
    term = { isa_position_id: isa_positions(:president).id, start_year: 2025 }
    alumnus = build_alumnus(alumni_positions_attributes: [ term, term ])
    alumnus.alumni_positions.last.mark_for_destruction

    assert_difference "AlumniPosition.count", 1 do
      assert alumnus.save, alumnus.errors.full_messages.join(", ")
    end
    assert_equal [ [ isa_positions(:president).id, 2025 ] ],
      alumnus.reload.alumni_positions.pluck(:isa_position_id, :start_year)
  end

  test "editing policy grants managers and linked alumni but never linked ISA members" do
    record = alumni(:amir)
    assert record.editable_by?(users(:manager))
    assert record.editable_by?(users(:alumni_student))
    assert_not alumni(:name_only).editable_by?(users(:alumni_student))
    assert_not record.editable_by?(users(:isa_member))
    assert_not record.editable_by?(nil)
    record.user = users(:isa_member)
    assert_not record.editable_by?(users(:isa_member))
    record.user = nil
    assert_not record.editable_by?(users(:alumni_student))
  end

  test "removed records remain editable by managers but not linked alumni or ISA members" do
    record = alumni(:amir)
    record.remove!(by: users(:manager))

    assert record.editable_by?(users(:manager))
    assert_not record.editable_by?(users(:alumni_student))
    assert_not record.editable_by?(users(:isa_member))
    assert_not record.editable_by?(nil)
    record.user = users(:isa_member)
    assert_not record.editable_by?(users(:isa_member))
    record.user = nil
    assert_not record.editable_by?(users(:alumni_student))

    record.reload.restore!(by: users(:manager))
    assert record.editable_by?(users(:alumni_student))
  end
end
