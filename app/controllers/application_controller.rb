# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  before_action :prevent_authenticated_caching
  before_action :require_login
  helper_method :current_user, :logged_in?

  private

  def current_user
    return @current_user if defined?(@current_user)

    @current_user = User.find_by(id: session[:user_id], active: true) if session[:user_id]
    @current_user = nil if @current_user && !@current_user.login_allowed?
    if @current_user && Rails.configuration.x.public_manager_testing
      role = session[:public_testing_role]
      @current_user.public_testing_role = User.roles.key?(role) ? role : "manager"
    end
    @current_user
  end

  def logged_in?
    current_user.present?
  end

  def require_login
    return if logged_in?

    reset_session
    redirect_to login_path, alert: "You need to sign in before continuing."
  end

  def prevent_authenticated_caching
    response.headers["Cache-Control"] = "no-store"
  end
end
