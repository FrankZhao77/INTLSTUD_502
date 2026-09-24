class CreateIsaPositions < ActiveRecord::Migration[8.1]
  def change
    create_table :isa_positions do |t|
      t.string :title, null: false
      t.text :description

      t.timestamps
    end
    add_index :isa_positions, "lower(title)", unique: true, name: "index_isa_positions_on_lower_title"
  end
end
