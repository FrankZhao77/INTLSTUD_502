require "test_helper"
require "timeout"

class AccessRequestSubmissionRaceTest < ActionDispatch::IntegrationTest
  self.use_transactional_tests = false

  test "simultaneous submissions converge on one pending request and scoped status" do
    email = "submission-race@example.com"
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(users(:manager),
      uid: "submission-race-google", info: { email: email, name: "Race Applicant" })
    browsers = 2.times.map do
      open_session.tap { |browser| browser.get "/auth/google_oauth2/callback" }
    end
    ready = Queue.new
    release = Queue.new
    barrier = proc do |record|
      if record.email == email
        ready << true
        Timeout.timeout(15) { release.pop }
      end
    end
    AccessRequest.set_callback(:create, :before, barrier)
    threads = browsers.map do |browser|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          browser.post access_requests_path, params: {
            access_request: { name: "Race Applicant", requested_role: "isa_member", graduation_year: 2026 }
          }
        end
      end
    end
    Timeout.timeout(15) { 2.times { ready.pop } }
    2.times { release << true }
    threads.each(&:value)

    request = AccessRequest.find_by!(email: email)
    assert_equal 1, AccessRequest.where(email: email).count
    assert request.pending?
    assert_not User.exists?(email: email)
    browsers.each do |browser|
      browser.assert_redirected_to access_request_status_path
      assert_equal request.id, browser.session[:access_request_id]
      assert_nil browser.session[:access_request_identity]
      assert_nil browser.session[:user_id]
      browser.follow_redirect!
      browser.assert_select "p", text: /waiting for approval/
      browser.get alumni_path
      browser.assert_redirected_to login_path
    end
  ensure
    2.times { release << true } if release
    threads&.each(&:join)
    AccessRequest.skip_callback(:create, :before, barrier) if barrier
    AccessRequest.where(email: email).delete_all
  end
end
