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

  test "deleting an alumnus removes its contacts and positions" do
    alumnus = alumni(:amir)
    assert_difference [ "ContactMethod.count", "AlumniPosition.count" ], -2 do
      alumnus.destroy
    end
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
end
