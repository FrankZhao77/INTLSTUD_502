# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

class AddGoogleIdentityToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :google_uid, :string
    add_index :users, :google_uid, unique: true
    add_column :users, :avatar_url, :string
    change_column_null :users, :password_digest, true
  end
end
