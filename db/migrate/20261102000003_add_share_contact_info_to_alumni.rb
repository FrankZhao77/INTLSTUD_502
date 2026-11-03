# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.
# Sprint 3 (US-22, SCRUM-85): defaults on, so existing records are unchanged when this ships.
class AddShareContactInfoToAlumni < ActiveRecord::Migration[8.1]
  def change
    add_column :alumni, :share_contact_info, :boolean, default: true, null: false
  end
end
