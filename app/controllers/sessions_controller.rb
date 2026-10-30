# AI-assisted code. Tool: oh-my-pi coding agent running gpt-6-astra, 2026-09-27.
# Prompt (summarized): add Google sign-in (OmniAuth) on the team's existing User
#   model so that only approved, active accounts can sign in, the Google
#   identity is bound on first sign-in and cannot be silently rebound,
#   verified unapproved accounts enter the access-request flow, and sign-out
#   clears the session, per the team's written specification and UAT US-01.
# Response: the sign-in, callback, failure and sign-out actions in this file.
# Reviewed, tested and edited by the INTLSTUD_502 team. Full specifications are
#   archived in the project notebook appendix; see README, "AI and LLM Disclaimer".

class SessionsController < ApplicationController
  skip_before_action :require_login, only: %i[new create failure]
  skip_forgery_protection only: :create

  def new
    redirect_to alumni_path if logged_in?
  end

  def create
    request_access = session.delete(:access_request_intent) &&
      request.env.fetch("omniauth.params", {})["entry_intent"] == "request_access"
    auth = request.env["omniauth.auth"]
    verified = auth&.dig("extra", "raw_info", "email_verified") || auth&.dig("extra", "raw_info", "verified_email")
    trusted = auth&.dig("provider") == "google_oauth2" && verified == true &&
      auth.dig("info", "email").present? && auth["uid"].present?
    user = if trusted
      User.from_google(email: auth.dig("info", "email"), uid: auth["uid"],
        avatar_url: auth.dig("info", "image"), name: auth.dig("info", "name"),
        allow_public_entry: !request_access)
    end

    reset_session
    if user
      session[:user_id] = user.id
      redirect_to alumni_path, notice: "Signed in with Google."
    elsif trusted
      email = auth.dig("info", "email").to_s.strip.downcase
      known_user = User.find_by(email: email)
      if known_user && !known_user.eligible_for_access_request?(uid: auth["uid"])
        own_identity = known_user.google_uid.blank? || known_user.google_uid == auth["uid"]
        message = if own_identity && !known_user.active?
          "This account has been deactivated. Contact support for help."
        elsif own_identity && known_user.record_removed?
          # Sprint 3, US-24: removed people contact ISA rather than re-requesting access.
          "Your alumni record has been removed, so this account can no longer sign in. Contact ISA to be let back in."
        else
          "Google sign-in was unsuccessful or this account is not authorized."
        end
        redirect_to login_path, alert: message
      elsif User.where(google_uid: auth["uid"]).where.not(id: known_user&.id).exists?
        redirect_to login_path, alert: "Google sign-in was unsuccessful or this account is not authorized."
      else
        access_request = AccessRequest.where(email: email).newest_first.first
        if access_request && (access_request.google_uid.blank? || access_request.google_uid == auth["uid"])
          session[:access_request_id] = access_request.id
          redirect_to access_request_status_path
        elsif access_request
          redirect_to login_path, alert: "Google sign-in was unsuccessful or this account is not authorized."
        else
          session[:access_request_identity] = { "uid" => auth["uid"], "email" => email, "name" => auth.dig("info", "name").to_s }
          redirect_to new_access_request_path
        end
      end
    else
      redirect_to login_path, alert: "Google sign-in was unsuccessful or this account is not authorized."
    end
  end

  def failure
    reset_session
    redirect_to login_path, alert: "Google sign-in was unsuccessful or this account is not authorized."
  end

  def destroy
    reset_session
    redirect_to login_path, notice: "You have signed out.", status: :see_other
  end
end
