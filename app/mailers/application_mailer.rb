class ApplicationMailer < ActionMailer::Base
  default from: -> { ENV.fetch("MAIL_FROM", "ISA Alumni Directory <no-reply@example.com>") }
  layout "mailer"
end
