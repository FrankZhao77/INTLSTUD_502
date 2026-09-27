class AlumniController < ApplicationController
  before_action :require_manager, only: [ :new, :create ]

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

  def index
    @alumni = Alumnus.alphabetical
    @query = params[:q].to_s.strip
    @alumni = @alumni.search_by_name(@query) if @query.present?
  end

  def show
    @alumnus = Alumnus.includes(:contact_methods, alumni_positions: :isa_position).find(params[:id])
    @contacts_by_type = @alumnus.contact_methods.group_by(&:contact_type)
    @position_history = @alumnus.alumni_positions.sort_by { |position| [ position.start_year, position.id ] }
  rescue ActiveRecord::RecordNotFound
    render :not_found, status: :not_found
  end

  private

  def require_manager
    render :forbidden, status: :forbidden unless current_user.manager?
  end

  def prepare_form
    @isa_positions = IsaPosition.order(:title)
    %w[email phone].each do |type|
      unless @alumnus.contact_methods.any? { |contact| contact.contact_type == type }
        @alumnus.contact_methods.build(contact_type: type)
      end
    end
    @alumnus.alumni_positions.build if @alumnus.alumni_positions.empty?
  end

  def alumnus_params
    params.require(:alumnus).permit(
      :first_name, :last_name, :graduation_year,
      contact_methods_attributes: [ :id, :contact_type, :contact_value, :_destroy ],
      alumni_positions_attributes: [ :id, :isa_position_id, :start_year, :end_year, :_destroy ]
    )
  end
end
