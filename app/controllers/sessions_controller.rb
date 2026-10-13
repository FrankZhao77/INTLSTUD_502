# AI-assisted code. Tool: oh-my-pi coding agent running gpt-6-astra, 2026-09-27.
# Prompt (summarized): add Google sign-in (OmniAuth) on the team's existing User
#   model so that only pre-registered, active accounts can sign in, the Google
#   identity is bound on first sign-in and cannot be silently rebound,
#   unregistered accounts are refused with an error, and sign-out clears the
#   session, per the team's written specification and UAT US-01.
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
    auth = request.env["omniauth.auth"]
    verified = auth&.dig("extra", "raw_info", "email_verified") || auth&.dig("extra", "raw_info", "verified_email")
    identity_verified = auth&.dig("provider") == "google_oauth2" && verified == true && auth["uid"].present?
    registered_user = User.find_by(email: auth.dig("info", "email").to_s.strip.downcase) if identity_verified
    inactive_identity = registered_user && !registered_user.active? &&
      (registered_user.google_uid.blank? || registered_user.google_uid == auth["uid"])
    user = if auth&.dig("provider") == "google_oauth2" && verified == true
      User.from_google(email: auth.dig("info", "email"), uid: auth["uid"], avatar_url: auth.dig("info", "image"),
                       first_name: auth.dig("info", "first_name"), last_name: auth.dig("info", "last_name"))
    end

    reset_session
    if user
      session[:user_id] = user.id
      redirect_to alumni_path, notice: "Signed in with Google."
    elsif inactive_identity
      redirect_to login_path, alert: "This account has been deactivated. Contact support for help."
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
