# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.
require "test_helper"

class AccessRequestEmailTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  class FailingDelivery
    def initialize(_settings); end

    def deliver!(_mail)
      raise Net::SMTPFatalError, "mail service rejected the message"
    end
  end

  setup do
    @request_record = AccessRequest.create!(name: "Nadia Haddad", email: "nadia@example.com", google_uid: "nadia-uid", graduation_year: 2024)
    sign_in_as(users(:manager))
  end

  test "US-23 0.1 0.2 approval emails the Google address with a link and sign-in instructions" do
    assert_emails 1 do
      patch approve_access_request_path(@request_record)
    end
    assert_redirected_to access_requests_path
    assert_equal "Access request approved.", flash[:notice]

    mail = ActionMailer::Base.deliveries.last
    assert_equal [ "nadia@example.com" ], mail.to
    assert_match(/approved/i, mail.subject)
    [ mail.text_part.body.to_s, mail.html_part.body.to_s ].each do |body|
      assert_match(/same Google account/i, body)
      assert_includes body, "Nadia Haddad"
    end
  end

  test "US-23 0.3 an undeliverable email leaves the approval in place and the person can sign in" do
    ActionMailer::Base.add_delivery_method :failing, FailingDelivery
    original_method = AccessRequestMailer.delivery_method
    original_raise = AccessRequestMailer.raise_delivery_errors
    AccessRequestMailer.delivery_method = :failing
    AccessRequestMailer.raise_delivery_errors = true
    begin
      patch approve_access_request_path(@request_record)
    ensure
      AccessRequestMailer.delivery_method = original_method
      AccessRequestMailer.raise_delivery_errors = original_raise
    end

    assert_redirected_to access_requests_path
    assert_match(/could not be sent/, flash[:notice])
    assert @request_record.reload.approved?
    user = User.find_by!(email: "nadia@example.com")
    assert user.login_allowed?
    assert user.alumnus
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(user, uid: user.google_uid)
    get "/auth/google_oauth2/callback"
    get alumni_path
    assert_response :success
  end

  test "US-23 0.3 the manager is told when email is not set up, and the approval still takes effect" do
    original_deliveries = AccessRequestMailer.perform_deliveries
    AccessRequestMailer.perform_deliveries = false
    begin
      assert_no_emails do
        patch approve_access_request_path(@request_record)
      end
    ensure
      AccessRequestMailer.perform_deliveries = original_deliveries
    end

    assert_redirected_to access_requests_path
    assert_match(/could not be sent/, flash[:notice])
    assert @request_record.reload.approved?
    assert User.find_by!(email: "nadia@example.com").login_allowed?
  end

  test "US-23 one email per approval, even if the approval is submitted twice" do
    assert_emails 1 do
      2.times { patch approve_access_request_path(@request_record) }
    end
    assert_equal "This request has already been decided.", flash[:alert]
  end

  test "US-23 rejection sends no email" do
    assert_no_emails do
      patch reject_access_request_path(@request_record)
    end
    assert @request_record.reload.rejected?
  end

  test "US-23 a member cannot trigger an approval email" do
    sign_in_as(users(:member))
    assert_no_emails do
      patch approve_access_request_path(@request_record)
    end
    assert_response :forbidden
    assert @request_record.reload.pending?
  end

  test "US-23 0.2 approval links use the configured site rather than the incoming host" do
    original_options = AccessRequestMailer.default_url_options
    AccessRequestMailer.default_url_options = { host: "isa.example.org", protocol: "https" }
    host! "browser.example.net"
    sign_in_as(users(:manager))

    patch approve_access_request_path(@request_record)

    mail = ActionMailer::Base.deliveries.last
    [ mail.text_part.body.to_s, mail.html_part.body.to_s ].each do |body|
      assert_includes body, "https://isa.example.org/"
      assert_not_includes body, "browser.example.net"
    end
  ensure
    AccessRequestMailer.default_url_options = original_options
  end

  test "US-23 0.3 disabled delivery warns the manager without undoing access" do
    original_delivery = AccessRequestMailer.perform_deliveries
    AccessRequestMailer.perform_deliveries = false
    assert_no_emails { patch approve_access_request_path(@request_record) }

    assert @request_record.reload.approved?
    assert_match(/could not be sent/, flash[:notice])
    user = User.find_by!(email: @request_record.email)
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(user, uid: user.google_uid)
    get "/auth/google_oauth2/callback"
    get alumni_path
    assert_response :success
  ensure
    AccessRequestMailer.perform_deliveries = original_delivery
  end
end
