class AlumniController < ApplicationController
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
end
