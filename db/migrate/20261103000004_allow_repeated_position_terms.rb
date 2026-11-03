class AllowRepeatedPositionTerms < ActiveRecord::Migration[8.1]
  def up
    remove_index :alumni_positions, name: "index_alumni_positions_uniqueness"
  end

  def down
    # The original unique index treats NULL start years as distinct.
    if select_value(<<~SQL)
      SELECT 1 FROM alumni_positions
      WHERE start_year IS NOT NULL
      GROUP BY alumnus_id, lower(title), start_year
      HAVING COUNT(*) > 1
      LIMIT 1
    SQL
      raise ActiveRecord::IrreversibleMigration,
        "Cannot restore position uniqueness while repeated title/start-year histories exist. No positions have been changed."
    end

    add_index :alumni_positions, "alumnus_id, lower(title), start_year", unique: true,
              name: "index_alumni_positions_uniqueness"
  end
end
