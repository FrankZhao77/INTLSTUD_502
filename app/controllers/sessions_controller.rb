class SessionsController < ApplicationController
  skip_before_action :require_login, only: %i[new create failure]
  skip_forgery_protection only: :create

  def new
    redirect_to alumni_path if logged_in?
  end

  def create
    auth = request.env["omniauth.auth"]
    verified = auth&.dig("extra", "raw_info", "email_verified") || auth&.dig("extra", "raw_info", "verified_email")
    user = if auth&.dig("provider") == "google_oauth2" && verified == true
      User.from_google(email: auth.dig("info", "email"), uid: auth["uid"], avatar_url: auth.dig("info", "image"))
    end

    reset_session
    if user
      session[:user_id] = user.id
      redirect_to alumni_path, notice: "Signed in with Google."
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
