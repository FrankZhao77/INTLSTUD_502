class AccessRequestsController < ApplicationController
  skip_before_action :require_login, only: %i[new create status reapply]
  before_action :require_manager, only: %i[index approve reject]
  before_action :refuse_denied_request_identity, only: %i[new create reapply]
  before_action :require_request_identity, only: :create

  def new
    return redirect_to alumni_path if logged_in?
    return redirect_to access_request_status_path if session[:access_request_id]

    identity = session[:access_request_identity]
    @access_request = AccessRequest.new(name: identity&.fetch("name"), email: identity&.fetch("email")) if identity
  end

  def create
    identity = session[:access_request_identity]
    known_user = User.find_by(email: identity.fetch("email"))
    if (known_user && !known_user.eligible_for_access_request?(uid: identity.fetch("uid"))) ||
        User.where(google_uid: identity.fetch("uid")).where.not(id: known_user&.id).exists?
      reset_session
      return redirect_to login_path, alert: "Please sign in again to check your account access."
    end
    existing = AccessRequest.where(email: identity.fetch("email")).newest_first.first
    # A rejected applicant may file a fresh request; pending or approved ones may not.
    return show_status_for(existing) if existing && !existing.rejected?

    @access_request = AccessRequest.new(params.require(:access_request).permit(
      :name, :graduation_year, :country, :profession, :phone, :share_contact_info,
      positions_attributes: [ :title, :start_year, :end_year ]
    ))
    @access_request.email = identity.fetch("email")
    @access_request.google_uid = identity.fetch("uid")
    if @access_request.save
      show_status_for(@access_request, notice: "Your request was sent. You will be able to sign in once a manager approves it.")
    else
      render :new, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotUnique
    show_status_for(AccessRequest.pending.find_by!(email: identity.fetch("email")))
  end

  def status
    @access_request = AccessRequest.find_by(id: session[:access_request_id])
    unless @access_request
      session.delete(:access_request_id)
      redirect_to new_access_request_path
    end
  end

  # A rejected applicant starts a new request with the Google identity verified for
  # the rejected one. Only the newest request for that email can be reopened this way.
  def reapply
    rejected = AccessRequest.find_by(id: session[:access_request_id])
    unless rejected&.rejected? && rejected.google_uid.present? &&
        AccessRequest.where(email: rejected.email).newest_first.first == rejected
      return redirect_to access_request_status_path, status: :see_other
    end

    session.delete(:access_request_id)
    session[:access_request_identity] = { "uid" => rejected.google_uid, "email" => rejected.email, "name" => rejected.name }
    redirect_to new_access_request_path, status: :see_other
  end

  def index
    @access_requests = AccessRequest.order(Arel.sql("CASE WHEN status = 'pending' THEN 0 ELSE 1 END")).newest_first
  end

  def approve
    decide("approved")
  end

  def reject
    decide("rejected")
  end

  private

  def refuse_denied_request_identity
    redirect_to login_path, alert: session[:access_request_denial] if session[:access_request_denial]
  end

  def require_manager
    render "alumni/forbidden", status: :forbidden unless current_user.manager?
  end

  def require_request_identity
    redirect_to new_access_request_path unless session[:access_request_identity]
  end

  def show_status_for(access_request, notice: nil)
    identity = session[:access_request_identity]
    if access_request.google_uid.present? && access_request.google_uid != identity.fetch("uid")
      reset_session
      return redirect_to login_path, alert: "Google sign-in was unsuccessful or this account is not authorized."
    end
    session.delete(:access_request_identity)
    session[:access_request_id] = access_request.id
    redirect_to access_request_status_path, notice: notice, status: :see_other
  end

  # Sprint 3 (US-23): runs after the approval is saved, so a mail failure cannot undo it.
  def approval_email_sent?(access_request)
    return false unless AccessRequestMailer.perform_deliveries

    site_url = root_url(**AccessRequestMailer.default_url_options)
    AccessRequestMailer.with(access_request: access_request, site_url: site_url).approved.deliver_now
    true
  rescue StandardError => error
    Rails.logger.error("Approval email failed for access request #{access_request.id}: #{error.class}")
    false
  end

  def decide(decision)
    access_request = AccessRequest.find(params[:id])
    access_request.decide!(manager: current_user, decision: decision,
                          approval_choice: params[:approval_choice], linked_alumnus_id: params[:linked_alumnus_id])
    notice = "Access request #{decision}."
    if decision == "approved" && !approval_email_sent?(access_request)
      notice += " The approval email could not be sent, so please let them know they can sign in."
    end
    redirect_to access_requests_path, notice: notice, status: :see_other
  rescue AccessRequest::DecisionError => error
    redirect_to access_requests_path, alert: error.message, status: :see_other
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique
    redirect_to access_requests_path, alert: "The request could not be approved. Check whether this account already exists.", status: :see_other
  end
end
