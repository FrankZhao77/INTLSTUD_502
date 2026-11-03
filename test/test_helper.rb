# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

require "simplecov"
SimpleCov.start "rails" do
  command_name "minitest-#{ENV.fetch("SIMPLECOV_COMMAND_NAME", "unit")}"
end

ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all
  end
end

class ActiveSupport::TestCase
  setup do
    @previous_omniauth_test_mode = OmniAuth.config.test_mode
    @previous_omniauth_mock_auth = OmniAuth.config.mock_auth.dup
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth = { default: nil }
  end

  teardown do
    OmniAuth.config.mock_auth = @previous_omniauth_mock_auth
    OmniAuth.config.test_mode = @previous_omniauth_test_mode
  end

  def insert_legacy_position(alumnus, **attributes)
    result = AlumniPosition.insert!({ alumnus_id: alumnus.id, start_year: nil, end_year: nil }.merge(attributes))
    AlumniPosition.find(result.rows.first.first)
  end

  def google_auth_for(user, **overrides)
    OmniAuth::AuthHash.new({
      provider: "google_oauth2",
      uid: "google-user-#{user.id}",
      info: { email: user.email, name: "Google Display Name", image: "https://example.com/avatar.png" },
      extra: { raw_info: { verified_email: true } }
    }.merge(overrides))
  end

  def mock_google_auth(user)
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(user)
  end
end

class ActionDispatch::IntegrationTest
  def sign_in_as(user)
    mock_google_auth(user)
    get "/auth/google_oauth2/callback"
  end
end
