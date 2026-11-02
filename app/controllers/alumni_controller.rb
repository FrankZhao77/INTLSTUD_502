# AI-assisted code. Tool: oh-my-pi coding agent running gpt-6-astra, 2026-09-27 to 2026-09-28.
# Prompt (summarized): implement the alumni directory actions for the Sprint 1 user
#   stories — browse and view (US-02), case-insensitive name search with a
#   "No alumni found" empty state (US-03), manager-only create and edit with
#   validation and retained form values (US-04/US-05), alumni-student edit of
#   their own linked record only (US-06), and restorable delete with manager
#   restore (US-07) — enforcing permissions in the controller, per the team's
#   written specifications and UAT acceptance criteria.
# Response: the actions, authorization filters, strong parameters and
#   rescue handling in this file, with the views and tests in the same commits.
# Reviewed, tested and edited by the INTLSTUD_502 team. Full specifications are
#   archived in the project notebook appendix; see README, "AI and LLM Disclaimer".
#
# AI-assisted code. Tool: Claude Code (Claude Opus 5.5), November 2026.
# Prompt (summarized): implement the remaining Sprint 3 Jira stories from their
#   acceptance criteria, starting with free-text positions and country (SCRUM-79).
# Response: the Sprint 3 changes to this controller and to the models, views,
#   migrations and tests that carry a Sprint 3 story reference.

class AlumniController < ApplicationController
  before_action :require_manager, only: [ :new, :create, :destroy, :deleted, :restore, :export ]
  before_action :find_editable_alumnus, only: [ :edit, :update ]

  def new
    @alumnus = Alumnus.new
    prepare_form
  end

  def create
    @alumnus = Alumnus.new(alumnus_params)
    @alumnus.created_by_user = current_user
    @alumnus.updated_by_user = current_user

    if @alumnus.save
      redirect_to alumni_path, notice: "Alumni record created"
    else
      prepare_form
      render :new, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotFound
    render :not_found, status: :not_found
  end

  def edit
    prepare_form
  end

  def update
    @alumnus.assign_attributes(alumnus_params)
    @alumnus.updated_by_user = current_user

    if @alumnus.save
      redirect_to alumnus_path(@alumnus), notice: "Alumni record updated", status: :see_other
    else
      prepare_form
      render :edit, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotFound
    render :not_found, status: :not_found
  end

  def destroy
    alumnus = Alumnus.active.find(params[:id])
    alumnus.remove!(by: current_user)
    notice = "Alumni record removed. You can restore it from Recently deleted."
    notice += " #{alumnus.full_name} can no longer sign in until it is restored." if alumnus.user_id.present?
    redirect_to alumni_path, notice: notice, status: :see_other
  rescue Alumnus::RemovalError => error
    redirect_to alumnus_path(alumnus), alert: error.message, status: :see_other
  rescue ActiveRecord::RecordNotFound
    render :not_found, status: :not_found
  end

  def deleted
    @alumni = Alumnus.removed.order(deleted_at: :desc, id: :desc).includes(:deleted_by_user)
  end

  def restore
    @alumnus = Alumnus.removed.find(params[:id])
    @alumnus.restore!(by: current_user)
    notice = "Alumni record restored."
    notice += " #{@alumnus.full_name} can sign in again." if @alumnus.user&.login_allowed?
    redirect_to alumnus_path(@alumnus), notice: notice, status: :see_other
  rescue ActiveRecord::RecordNotFound
    render :not_found, status: :not_found
  end

  def index
    @alumni = directory_alumni
    @graduation_years = Alumnus.active.where.not(graduation_year: nil).distinct.order(graduation_year: :desc).pluck(:graduation_year)
  end

  # Sprint 3 (US-21): exports exactly what the directory is showing.
  def export
    send_data DirectoryExport.new(directory_alumni).to_csv,
              filename: "alumni-directory-#{Date.current.iso8601}.csv", type: "text/csv; charset=utf-8"
  end

  def show
    scope = current_user.manager? ? Alumnus.all : Alumnus.active
    @alumnus = scope.includes(:contact_methods, :deleted_by_user, :alumni_positions).find(params[:id])
    @contact_info_visible = @alumnus.contact_info_visible_to?(current_user)
    @contacts_by_type = @contact_info_visible ? @alumnus.contact_methods.group_by(&:contact_type) : {}
    @position_history = @alumnus.alumni_positions.sort_by { |position| [ -position.start_year, position.id ] }
  rescue ActiveRecord::RecordNotFound
    render :not_found, status: :not_found
  end

  private

  # Sprint 3 (US-20): sort and filters come from the URL so they survive together.
  def directory_alumni
    @query = params[:q].to_s.strip
    @year = params[:year].to_s[/\A\d{4}\z/]
    @country = params[:country].to_s.strip
    @position = params[:position].to_s.strip
    @sort = %w[name graduation_year country].include?(params[:sort]) ? params[:sort] : "name"
    @direction = params[:direction] == "desc" ? "desc" : "asc"
    Alumnus.directory(query: @query, year: @year, country: @country, position: @position, sort: @sort, direction: @direction)
  end

  def require_manager
    render :forbidden, status: :forbidden unless current_user.manager?
  end

  def find_editable_alumnus
    @alumnus = Alumnus.active.includes(:contact_methods, :alumni_positions).find(params[:id])
    render :forbidden, status: :forbidden unless @alumnus.editable_by?(current_user)
  rescue ActiveRecord::RecordNotFound
    render :not_found, status: :not_found
  end

  def prepare_form
    %w[email phone].each do |type|
      unless @alumnus.contact_methods.any? { |contact| contact.contact_type == type && !contact.marked_for_destruction? }
        @alumnus.contact_methods.build(contact_type: type)
      end
    end
    @alumnus.alumni_positions.build if @alumnus.alumni_positions.empty?
  end

  def alumnus_params
    params.require(:alumnus).permit(
      :first_name, :last_name, :graduation_year, :nationality, :profession, :share_contact_info,
      contact_methods_attributes: [ :id, :contact_type, :contact_value, :_destroy ],
      alumni_positions_attributes: [ :id, :title, :start_year, :end_year, :_destroy ]
    )
  end
end
