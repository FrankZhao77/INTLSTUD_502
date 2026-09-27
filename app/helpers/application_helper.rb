module ApplicationHelper
  def display_optional(value)
    value.presence || "Not provided"
  end

  def user_role_label(user)
    { "manager" => "Manager", "alumni_student" => "Alumni student", "isa_member" => "ISA member" }.fetch(user.role)
  end
end
