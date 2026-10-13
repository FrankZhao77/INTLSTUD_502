require "test_helper"

class AlumniPositionTest < ActiveSupport::TestCase
  test "a blank end year means the position is still held" do
    position = AlumniPosition.new(alumnus: alumni(:name_only), isa_position: isa_positions(:president), start_year: 2025)
    assert position.valid?
    assert position.current?
  end

  test "end year cannot come before start year" do
    position = AlumniPosition.new(alumnus: alumni(:name_only), isa_position: isa_positions(:president),
                                  start_year: 2025, end_year: 2024)
    assert_not position.valid?
    assert_includes position.errors.attribute_names, :end_year
  end

  test "a selected position requires its start year even when an end year is supplied" do
    position = AlumniPosition.new(alumnus: alumni(:name_only), isa_position: isa_positions(:president),
                                  end_year: 2025)
    assert_not position.valid?
    assert_includes position.errors.details[:start_year], { error: :blank }
  end

  test "a term can start and end in the same year" do
    position = AlumniPosition.new(alumnus: alumni(:name_only), isa_position: isa_positions(:president),
                                  start_year: 2025, end_year: 2025)
    assert position.valid?
    assert_not position.current?
  end

  test "database rejects end year before start year" do
    assert_raises(ActiveRecord::StatementInvalid) do
      alumni_positions(:amir_president).update_column(:end_year, 2000)
    end
  end

  test "rejects the same position and start year twice for one alumnus" do
    duplicate = alumni_positions(:amir_president).dup
    assert_not duplicate.valid?
  end
end
