# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

class AddRemovalMetadataToAlumni < ActiveRecord::Migration[8.1]
  def change
    add_column :alumni, :deleted_at, :datetime
    add_index :alumni, :deleted_at
    add_reference :alumni, :deleted_by_user, null: true, foreign_key: { to_table: :users }
  end
end
