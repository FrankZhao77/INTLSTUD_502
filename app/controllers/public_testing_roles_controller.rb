class PublicTestingRolesController < ApplicationController
  def update
    return head :not_found if UatContext.active? || !Rails.configuration.x.public_manager_testing
    return head :bad_request unless %w[manager alumni_student].include?(params[:role])

    session[:public_testing_role] = params[:role]
    redirect_to alumni_path, status: :see_other
  end
end
