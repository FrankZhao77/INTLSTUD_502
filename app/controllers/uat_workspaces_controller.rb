class UatWorkspacesController < ApplicationController
  skip_before_action :require_login
  before_action :require_workspace_availability

  def show
    require_login unless UatContext.active?
  end

  def create
    return redirect_to uat_workspace_path if UatContext.active?
    unless logged_in?
      require_login
      return
    end

    start_workspace!(owner_user_id: current_user.id)
  end

  def reset
    return head :not_found unless UatContext.active? && @uat_owner

    start_workspace!(owner_user_id: @uat_owner.id, old_schema: UatContext.schema)
  end

  def destroy
    return head :not_found unless UatContext.active? && @uat_owner

    UatWorkspace.destroy!(UatContext.schema)
    reset_session
    session.delete(:uat_schema)
    session[:user_id] = @uat_owner.id
    cookies.delete(:uat_workspace)
    redirect_to alumni_path, notice: "UAT workspace deleted. Your original staging account has been restored.", status: :see_other
  end

  private

  def require_workspace_availability
    head :not_found unless UatWorkspace.enabled?
  end

  def start_workspace!(owner_user_id:, old_schema: nil)
    schema = UatWorkspace.create!
    begin
      manager_id = UatWorkspace.within(schema) { User.find_by!(email: UatWorkspace.identities.fetch("manager")[:email]).id }
      UatWorkspace.destroy!(old_schema) if old_schema
    rescue StandardError
      UatWorkspace.destroy!(schema)
      raise
    end

    reset_session
    session[:uat_schema] = schema
    session[:user_id] = manager_id
    expires_at = Time.current + UatWorkspace::LIFETIME
    cookies.encrypted[:uat_workspace] = {
      value: { schema: schema, owner_user_id: owner_user_id, expires_at: expires_at.to_i },
      expires: expires_at, httponly: true, secure: request.ssl?, same_site: :lax
    }
    redirect_to uat_workspace_path, notice: "Synthetic UAT workspace is ready. Signed in as its manager.", status: :see_other
  end
end
