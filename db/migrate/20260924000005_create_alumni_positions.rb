class CreateAlumniPositions < ActiveRecord::Migration[8.1]
  def change
    create_table :alumni_positions do |t|
      t.references :alumnus, null: false, foreign_key: { on_delete: :cascade }
      t.references :isa_position, null: false, foreign_key: { on_delete: :restrict }
      t.integer :start_year, null: false
      t.integer :end_year

      t.timestamps
    end
    add_index :alumni_positions, [ :alumnus_id, :isa_position_id, :start_year ], unique: true,
              name: "index_alumni_positions_uniqueness"
    add_check_constraint :alumni_positions, "end_year IS NULL OR end_year >= start_year",
                         name: "alumni_positions_year_order_check"
  end
end
