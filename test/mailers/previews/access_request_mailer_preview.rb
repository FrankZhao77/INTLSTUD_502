class AccessRequestMailerPreview < ActionMailer::Preview
  def approved
    request = AccessRequest.new(name: "Preview Member", email: "preview@example.com")
    site_url = Rails.application.routes.url_helpers.root_url(host: "localhost", port: 3000)
    AccessRequestMailer.with(access_request: request, site_url: site_url).approved
  end
end
