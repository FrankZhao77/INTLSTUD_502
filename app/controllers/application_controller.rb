# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  prepend_around_action :isolate_uat_workspace

  before_action :prevent_authenticated_caching
  before_action :require_login
  helper_method :current_user, :logged_in?

  private

  def reset_session
    super
    session[:uat_schema] = UatContext.schema if UatContext.active?
    remove_instance_variable(:@current_user) if defined?(@current_user)
  end

  def isolate_uat_workspace
    workspace = cookies.encrypted[:uat_workspace]
    workspace = nil unless workspace.is_a?(Hash)
    marker = session[:uat_schema]
    schema = workspace&.dig("schema")
    valid = UatWorkspace.enabled? && UatWorkspace.valid_schema?(schema) &&
      workspace["expires_at"].is_a?(Integer) && workspace["expires_at"] > Time.current.to_i &&
      workspace["expires_at"] <= (Time.current + UatWorkspace::LIFETIME).to_i

    # Clear any sandbox ID before even considering an ordinary User lookup.
    if marker.present? && (!valid || marker != schema)
      reset_session
    end
    unless valid
      reset_session if workspace
      cookies.delete(:uat_workspace)
      return yield
    end

    ActiveRecord::Base.connection_pool.with_connection do
      @uat_owner = User.find_by(id: workspace["owner_user_id"], active: true)
      unless @uat_owner&.login_allowed? && UatWorkspace.exists?(schema)
        reset_session
        cookies.delete(:uat_workspace)
        return yield
      end

      reset_session unless session[:uat_schema] == schema
      session[:uat_schema] = schema
      @uat_workspace_cookie = workspace
      UatWorkspace.within(schema) { yield }
    end
  end

  def current_user
    return @current_user if defined?(@current_user)

    @current_user = User.find_by(id: session[:user_id], active: true) if session[:user_id]
    @current_user = nil if @current_user && !@current_user.login_allowed?
    @current_user.public_testing_role = session[:public_testing_role] if @current_user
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
