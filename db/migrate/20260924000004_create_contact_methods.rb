class CreateContactMethods < ActiveRecord::Migration[8.1]
  def change
    create_table :contact_methods do |t|
      t.references :alumnus, null: false, foreign_key: { on_delete: :cascade }
      t.string :contact_type, null: false
      t.string :contact_value, null: false
      t.boolean :is_primary, null: false, default: false

      t.timestamps
    end
    add_index :contact_methods, [ :alumnus_id, :contact_type ], unique: true, where: "is_primary",
              name: "index_contact_methods_one_primary_per_type"
    add_check_constraint :contact_methods, "contact_type IN ('email', 'phone', 'linkedin', 'other')",
                         name: "contact_methods_contact_type_check"
  end
end
