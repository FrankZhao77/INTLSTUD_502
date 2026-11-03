# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.
# Sprint 3 (US-23, SCRUM-81): tells a requester they can sign in once a manager approves them.
class AccessRequestMailer < ApplicationMailer
  def approved
    @access_request = params.fetch(:access_request)
    @site_url = params.fetch(:site_url)
    mail to: @access_request.email, subject: "Your ISA Alumni Directory access was approved"
  end
end
