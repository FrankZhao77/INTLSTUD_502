class MakePositionStartYearOptional < ActiveRecord::Migration[8.1]
  def up
    change_column_null :alumni_positions, :start_year, true
  end

  def down
    if select_value("SELECT 1 FROM alumni_positions WHERE start_year IS NULL LIMIT 1")
      raise ActiveRecord::IrreversibleMigration,
        "Cannot require start_year while positions without a start year exist; supply their real years before retrying rollback. No positions have been changed."
    end

    change_column_null :alumni_positions, :start_year, false
  end
end
