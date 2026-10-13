class MyProfilesController < ApplicationController
  before_action :require_alumni_student

  def show
    @profile = current_user.alumnus
    redirect_to alumnus_path(@profile) if @profile && !@profile.removed?
  end

  def create
    current_user.with_lock do
      # with_lock reloads the account, so authorization and ownership use its
      # current state even when another request changed it while we waited.
      unless eligible_for_profile?
        render "alumni/forbidden", status: :forbidden
        next
      end

      @profile = current_user.alumnus
      unless @profile
        @profile = Alumnus.create!(
          first_name: current_user.first_name,
          last_name: current_user.last_name,
          user: current_user,
          created_by_user: current_user,
          updated_by_user: current_user
        )
      end

      if @profile.removed?
        render :show, status: :conflict
      else
        redirect_to edit_alumnus_path(@profile), status: :see_other
      end
    end
  end

  private

  def eligible_for_profile?
    current_user.login_allowed? && current_user.alumni_student? && !current_user.manager?
  end

  def require_alumni_student
    render "alumni/forbidden", status: :forbidden unless eligible_for_profile?
  end
end
