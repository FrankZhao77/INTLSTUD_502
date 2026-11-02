class AddFullProfileToAccessRequests < ActiveRecord::Migration[8.1]
  def change
    add_column :access_requests, :country, :string
    add_column :access_requests, :profession, :string
    add_column :access_requests, :phone, :string
    add_column :access_requests, :positions, :jsonb, default: [], null: false
    add_reference :access_requests, :user, foreign_key: true
    add_reference :access_requests, :linked_alumnus, foreign_key: { to_table: :alumni }
    add_column :access_requests, :approval_choice, :string
    add_check_constraint :access_requests, "jsonb_typeof(positions) = 'array'", name: "access_requests_positions_array"
  end
end
