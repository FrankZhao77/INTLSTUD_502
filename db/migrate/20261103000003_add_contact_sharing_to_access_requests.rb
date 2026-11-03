class AddContactSharingToAccessRequests < ActiveRecord::Migration[8.1]
  def change
    add_column :access_requests, :share_contact_info, :boolean, default: true, null: false
  end
end
