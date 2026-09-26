class CreateAlumni < ActiveRecord::Migration[8.1]
  def change
    create_table :alumni do |t|
      t.string :first_name, null: false
      t.string :last_name, null: false
      t.integer :graduation_year
      t.references :user, foreign_key: { on_delete: :nullify }, index: { unique: true }
      t.references :created_by_user, null: false, foreign_key: { to_table: :users, on_delete: :restrict }
      t.references :updated_by_user, null: false, foreign_key: { to_table: :users, on_delete: :restrict }

      t.timestamps
    end
    add_index :alumni, [ :last_name, :first_name ]
    add_check_constraint :alumni, "graduation_year BETWEEN 1900 AND 2100", name: "alumni_graduation_year_check"
  end
end
