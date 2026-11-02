require "test_helper"
require Rails.root.join("db/migrate/20261103000001_make_position_start_year_optional")

class PositionStartYearMigrationTest < ActiveSupport::TestCase
  test "US-16 optional-year migration up and down preserve populated position history" do
    migration = MakePositionStartYearOptional.new
    before = AlumniPosition.order(:id).map(&:attributes)
    assert_not_empty before

    migration.down
    assert_not start_year_column.null
    assert_equal before, AlumniPosition.order(:id).map(&:attributes)

    migration.up
    assert start_year_column.null
    assert_equal before, AlumniPosition.order(:id).map(&:attributes)

    title_only = alumni(:name_only).alumni_positions.create!(title: "Cultural liaison")
    end_only = alumni(:name_only).alumni_positions.create!(title: "Secretary", end_year: 2025)
    assert_nil title_only.reload.start_year
    assert_nil end_only.reload.start_year
    assert_equal 2025, end_only.end_year
  ensure
    AlumniPosition.reset_column_information
  end

  test "US-16 rollback refuses missing years without changing or discarding any position" do
    migration = MakePositionStartYearOptional.new
    alumni(:name_only).alumni_positions.create!(title: "Cultural liaison")
    alumni(:name_only).alumni_positions.create!(title: "Secretary", end_year: 2025)
    before = AlumniPosition.order(:id).map(&:attributes)

    error = assert_raises(ActiveRecord::IrreversibleMigration) { migration.down }
    assert_match(/positions without a start year exist/, error.message)
    assert start_year_column.null
    assert_equal before, AlumniPosition.order(:id).map(&:attributes)
  ensure
    AlumniPosition.reset_column_information
  end

  private

  def start_year_column
    AlumniPosition.connection.columns(:alumni_positions).find { |column| column.name == "start_year" }
  end
end
