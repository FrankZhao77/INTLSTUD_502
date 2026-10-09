# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

module ApplicationHelper
  def display_optional(value)
    value.presence || "Not provided"
  end

  def user_role_label(user)
    return "Manager (public testing)" if Rails.configuration.x.public_manager_testing && user.manager?

    { "manager" => "Manager", "alumni_student" => "Alumni student", "isa_member" => "ISA member" }.fetch(user.role)
  end
end
