require "test_helper"

class AlumniPositionTest < ActiveSupport::TestCase
  test "a blank end year means the position is still held" do
    position = AlumniPosition.new(alumnus: alumni(:name_only), title: "President", start_year: 2025)
    assert position.valid?
    assert position.current?
  end

  test "end year cannot come before start year" do
    position = AlumniPosition.new(alumnus: alumni(:name_only), title: "President",
                                  start_year: 2025, end_year: 2024)
    assert_not position.valid?
    assert_includes position.errors.attribute_names, :end_year
  end

  test "US-16 0.2 0.3 0.4 optional years validate and render independently" do
    [ [ nil, nil, "" ], [ nil, 2025, "2025" ],
      [ 2025, nil, "2025 – to present" ], [ 2025, 2026, "2025 – 2026" ] ].each do |start_year, end_year, label|
      position = AlumniPosition.new(alumnus: alumni(:name_only), title: "President",
                                    start_year: start_year, end_year: end_year)
      assert position.valid?, position.errors.full_messages.join(", ")
      assert_equal label, position.years_held
      assert_equal start_year.present? && end_year.nil?, position.current?
    end
  end

  test "US-16 0.5 each supplied year must be an integer even without the other year" do
    [ :start_year, :end_year ].each do |field|
      [ "invalid", "2025.5" ].each do |value|
        position = AlumniPosition.new(alumnus: alumni(:name_only), title: "President", field => value)
        assert_not position.valid?
        assert_includes position.errors.attribute_names, field
      end
    end
  end

  test "a term can start and end in the same year" do
    position = AlumniPosition.new(alumnus: alumni(:name_only), title: "President",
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
