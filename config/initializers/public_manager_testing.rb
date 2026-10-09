enabled = ENV["PUBLIC_MANAGER_TESTING"] == "true"

if enabled && ENV["APP_DEPLOYMENT"] != "staging"
  raise "PUBLIC_MANAGER_TESTING requires APP_DEPLOYMENT=staging; refusing to start"
end

Rails.application.config.x.public_manager_testing = enabled
