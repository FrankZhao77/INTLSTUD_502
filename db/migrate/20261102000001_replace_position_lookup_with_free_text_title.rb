# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.
# Sprint 3 (US-16, SCRUM-79): ISA position titles change from year to year, so each
# position-history row stores its own typed title. Existing titles are copied onto
# their rows before the fixed list is removed.
class ReplacePositionLookupWithFreeTextTitle < ActiveRecord::Migration[8.1]
  def up
    add_column :alumni_positions, :title, :string
    execute <<~SQL.squish
      UPDATE alumni_positions SET title = isa_positions.title
      FROM isa_positions WHERE isa_positions.id = alumni_positions.isa_position_id
    SQL
    change_column_null :alumni_positions, :title, false
    add_check_constraint :alumni_positions, "btrim(title) <> ''", name: "alumni_positions_title_present"

    remove_foreign_key :alumni_positions, :isa_positions
    remove_index :alumni_positions, name: "index_alumni_positions_uniqueness"
    remove_index :alumni_positions, name: "index_alumni_positions_on_isa_position_id"
    remove_column :alumni_positions, :isa_position_id
    add_index :alumni_positions, "alumnus_id, lower(title), start_year", unique: true,
              name: "index_alumni_positions_uniqueness"

    drop_table :isa_positions
  end

  # Rebuilds the list from the titles in use. Titles differing only by case share one
  # row, and list descriptions removed by #up cannot be recovered.
  def down
    create_table :isa_positions do |t|
      t.string :title, null: false
      t.text :description
      t.timestamps
    end
    add_index :isa_positions, "lower(title)", unique: true, name: "index_isa_positions_on_lower_title"
    execute <<~SQL.squish
      INSERT INTO isa_positions (title, created_at, updated_at)
      SELECT DISTINCT ON (lower(title)) title, NOW(), NOW() FROM alumni_positions ORDER BY lower(title), title
    SQL

    remove_index :alumni_positions, name: "index_alumni_positions_uniqueness"
    add_reference :alumni_positions, :isa_position, foreign_key: { on_delete: :restrict }
    execute <<~SQL.squish
      UPDATE alumni_positions SET isa_position_id = isa_positions.id
      FROM isa_positions WHERE lower(isa_positions.title) = lower(alumni_positions.title)
    SQL
    change_column_null :alumni_positions, :isa_position_id, false
    add_index :alumni_positions, [ :alumnus_id, :isa_position_id, :start_year ], unique: true,
              name: "index_alumni_positions_uniqueness"

    remove_check_constraint :alumni_positions, name: "alumni_positions_title_present"
    remove_column :alumni_positions, :title
  end
end
