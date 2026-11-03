require "test_helper"
require Rails.root.join("db/migrate/20261103000004_allow_repeated_position_terms")

class RepeatedPositionTermsMigrationTest < ActiveSupport::TestCase
  test "rollback and upgrade preserve histories and restore the original expression index" do
    migration = AllowRepeatedPositionTerms.new
    2.times { alumni(:name_only).alumni_positions.create!(title: "President", end_year: 2026) }
    before = AlumniPosition.order(:id).map(&:attributes)

    migration.down
    index = uniqueness_index
    assert index.unique
    assert_match(/alumnus_id, lower\(.*title.*\), start_year/, index.columns)
    assert_equal before, AlumniPosition.order(:id).map(&:attributes)

    migration.up
    assert_nil uniqueness_index
    assert_equal before, AlumniPosition.order(:id).map(&:attributes)
    2.times do |offset|
      alumni(:name_only).alumni_positions.create!(title: "President", start_year: 2025, end_year: 2026 + offset)
    end
    assert_equal 2, alumni(:name_only).alumni_positions.where(title: "President", start_year: 2025).count
  end

  test "rollback refuses case insensitive dated duplicates without changing any history" do
    migration = AllowRepeatedPositionTerms.new
    alumni(:name_only).alumni_positions.create!(title: "President", start_year: 2025, end_year: 2026)
    alumni(:name_only).alumni_positions.create!(title: "PRESIDENT", start_year: 2025, end_year: 2027)
    before = AlumniPosition.order(:id).map(&:attributes)

    error = assert_raises(ActiveRecord::IrreversibleMigration) { migration.down }
    assert_match(/repeated title\/start-year histories exist/, error.message)
    assert_nil uniqueness_index
    assert_equal before, AlumniPosition.order(:id).map(&:attributes)
  end

  private

  def uniqueness_index
    AlumniPosition.connection.indexes(:alumni_positions).find { |index| index.name == "index_alumni_positions_uniqueness" }
  end
end
