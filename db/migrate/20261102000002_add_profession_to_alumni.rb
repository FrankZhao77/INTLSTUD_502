# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.
# Sprint 3 (US-26, SCRUM-91): optional current profession / employer.
class AddProfessionToAlumni < ActiveRecord::Migration[8.1]
  def change
    add_column :alumni, :profession, :string
  end
end
