class CreateAccessRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :access_requests do |t|
      t.string :email, null: false
      t.string :google_uid
      t.string :name, null: false
      t.string :requested_role, null: false
      t.integer :graduation_year
      t.string :status, null: false, default: "pending"
      t.references :decided_by_user, foreign_key: { to_table: :users }
      t.datetime :decided_at
      t.timestamps
    end

    add_index :access_requests, :status
    add_index :access_requests, [ :email, :status ], unique: true, where: "status = 'pending'"
    add_check_constraint :access_requests, "email = lower(btrim(email)) AND email <> ''", name: "access_requests_normalized_email"
    add_check_constraint :access_requests, "btrim(name) <> ''", name: "access_requests_name_present"
    add_check_constraint :access_requests, "requested_role IN ('alumni_student', 'isa_member')", name: "access_requests_valid_role"
    add_check_constraint :access_requests, "graduation_year BETWEEN 1900 AND 2100", name: "access_requests_valid_year"
    add_check_constraint :access_requests, "status IN ('pending', 'approved', 'rejected')", name: "access_requests_valid_status"
  end
end
