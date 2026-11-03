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

  test "new terms require a start year while legacy terms retain their display" do
    [ [ nil, nil, "" ], [ nil, 2025, "2025" ],
      [ 2025, nil, "2025 – to present" ], [ 2025, 2026, "2025 – 2026" ] ].each do |start_year, end_year, label|
      position = AlumniPosition.new(alumnus: alumni(:name_only), title: "President",
                                    start_year: start_year, end_year: end_year)
      if start_year
        assert position.valid?, position.errors.full_messages.join(", ")
      else
        assert_not position.valid?
        assert_includes position.errors[:start_year], "is required"
        position = insert_legacy_position(alumni(:name_only), title: "President", end_year: end_year)
      end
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

  test "identical title and start years persist as independent history entries" do
    [ 2025 ].each do |start_year|
      first = alumni(:name_only).alumni_positions.create!(title: "President", start_year: start_year, end_year: 2026)
      second = alumni(:name_only).alumni_positions.create!(title: "President", start_year: start_year, end_year: 2027)
      assert_not_equal first.id, second.id
      assert_equal [ 2026, 2027 ], [ first.reload.end_year, second.reload.end_year ]

      first.update!(end_year: 2028)
      assert_equal 2027, second.reload.end_year
      first.destroy!
      assert_equal 2027, second.reload.end_year
    end
  end

  test "legacy history can remain unchanged but edits require a start year" do
    position = insert_legacy_position(alumni(:name_only), title: "Legacy")
    assert position.valid?
    assert_not position.update(title: "Corrected")
    assert_includes position.errors[:start_year], "is required"
    assert_equal "Legacy", position.reload.title
    assert position.update(title: "Corrected", start_year: 2020)
  end

  test "clearing a dated term start year is rejected without changing history" do
    position = alumni_positions(:amir_president)
    original = position.attributes
    assert_not position.update(start_year: nil, title: "Unsaved")
    assert_includes position.errors[:start_year], "is required"
    assert_equal original, position.reload.attributes
  end
end
