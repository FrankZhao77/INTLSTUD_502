# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.
# help_tip, role_summary and support_email: see the header in app/controllers/help_controller.rb.

module ApplicationHelper
  ROLE_SUMMARIES = {
    "manager" => "Managers can browse and search the directory, and can add, change, remove, and restore any alumni record.",
    "member" => "Members can browse and search the directory, and can change their own linked profile."
  }.freeze

  ROLE_LABELS = { "manager" => "Manager", "member" => "Member" }.freeze

  def display_optional(value)
    value.presence || "Not provided"
  end

  DIRECTORY_PARAMS = %i[q year country position sort direction].freeze

  def directory_params(**overrides)
    request.query_parameters.symbolize_keys.slice(*DIRECTORY_PARAMS).merge(overrides)
  end

  # A directory column heading that sorts by that column; a second click reverses it.
  def directory_sort_heading(label, column)
    active = @sort == column
    next_direction = active && @direction == "asc" ? "desc" : "asc"
    indicator = active ? (@direction == "asc" ? " ▲" : " ▼") : ""
    tag.th(scope: "col", aria: { sort: active ? (@direction == "asc" ? "ascending" : "descending") : "none" }) do
      link_to "#{label}#{indicator}", alumni_path(directory_params(sort: column, direction: next_direction))
    end
  end

  def current_navigation_section
    case controller_name
    when "help" then :help
    when "users" then :users
    when "my_profiles" then :profile
    when "alumni"
      current_user&.member? && @alumnus&.user_id == current_user.id ? :profile : :directory
    when "access_requests" then :directory
    end
  end

  def user_role_label(user)
    ROLE_LABELS.fetch(user.role)
  end

  def user_access_status(user)
    if user.public_test_account?
      return user.active? ? "Awaiting approval" : "Inactive — awaiting approval"
    end
    return "Inactive" unless user.active?

    user.record_removed? ? "No access (alumni record removed)" : "Active"
  end

  def role_summary(user)
    ROLE_SUMMARIES.fetch(user.role)
  end

  def support_email
    ENV.fetch("SUPPORT_EMAIL", "frankzhao@tamu.edu")
  end

  # A small "?" button that reveals a short explanation and a link to the matching guide section.
  def help_tip(topic, anchor: nil, &block)
    tag.details(class: "help-tip", data: {
      controller: "help-tip",
      action: "toggle->help-tip#reposition keydown.esc->help-tip#close click@window->help-tip#closeOutside"
    }) do
      safe_join([
        tag.summary do
          safe_join([ tag.span("?", aria: { hidden: true }), tag.span("Help: #{topic}", class: "visually-hidden") ])
        end,
        tag.div(class: "help-tip-body", data: { help_tip_target: "body" }) do
          safe_join([ tag.p(capture(&block)), link_to("Read more in the guide", help_path(anchor: anchor)) ])
        end
      ])
    end
  end
end
