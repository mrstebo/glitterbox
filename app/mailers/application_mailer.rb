class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAIL_FROM", "Glitterbox <hello@glitterbox.page>")
  layout "mailer"

  # Links go to the app's own host (APP_HOST, the same as config.hosts), so
  # they work in development too, where the app is on glitterbox.localhost.
  def default_url_options = super.merge(host: Rails.configuration.x.app_host)
end
