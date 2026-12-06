require "active_support/core_ext/integer/time"

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Code is not reloaded between requests.
  config.enable_reloading = false

  # Eager load code on boot for better performance and memory savings (ignored by Rake tasks).
  config.eager_load = true

  # Full error reports are disabled.
  config.consider_all_requests_local = false

  # Turn on fragment caching in view templates.
  config.action_controller.perform_caching = true

  # Cache assets for far-future expiry since they are all digest stamped.
  config.public_file_server.headers = { "cache-control" => "public, max-age=#{1.year.to_i}" }

  # Enable serving of images, stylesheets, and JavaScripts from an asset server.
  # config.asset_host = "http://assets.example.com"

  # Store uploaded files on the local file system (see config/storage.yml for options).
  config.active_storage.service = :local

  # Northflank's load balancer handles HTTPS and talks plain HTTP to the app.
  config.assume_ssl = true

  # Force all access to the app over SSL, use Strict-Transport-Security, and use secure cookies.
  config.force_ssl = true

  # Skip http-to-https redirect for the health check, which Northflank calls over plain HTTP.
  config.ssl_options = { redirect: { exclude: ->(request) { request.path == "/up" } } }

  # Cookies named __Host-… can only be set by this exact host, over HTTPS, for
  # the whole site. So nothing on another mrstebo.co.uk subdomain can plant a
  # cookie that shadows ours (cookie tossing). Browsers refuse them over plain
  # HTTP, which is why development and tests keep the ordinary names.
  config.session_store :cookie_store, key: "__Host-glitterbox_session"
  config.x.session_cookie = :"__Host-session_id"

  # Log to STDOUT with the current request id as a default log tag.
  config.log_tags = [ :request_id ]
  config.logger   = ActiveSupport::TaggedLogging.logger(STDOUT)

  # Change to "debug" to log everything (including potentially personally-identifiable information!).
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")

  # Prevent health checks from clogging up the logs.
  config.silence_healthcheck_path = "/up"

  # Don't log any deprecations.
  config.active_support.report_deprecations = false

  # Replace the default in-process memory cache store with a durable alternative.
  config.cache_store = :solid_cache_store

  # Replace the default in-process and non-durable queuing backend for Active Job.
  config.active_job.queue_adapter = :solid_queue
  config.solid_queue.connects_to = { database: { writing: :queue } }

  # Ignore bad email addresses and do not raise email delivery errors.
  # Set this to true and configure the email server for immediate delivery to raise delivery errors.
  # config.action_mailer.raise_delivery_errors = false

  # Links in emails point at the app (APP_HOST, like config.hosts).
  config.action_mailer.default_url_options = { host: ENV.fetch("APP_HOST", "glitterbox.mrstebo.co.uk"), protocol: "https" }

  # Email goes out through Amazon SES's SMTP interface. The username and
  # password are template argument overrides on Northflank, never in the repo.
  # Without them (say, a local production build), mail isn't sent at all.
  if ENV["SMTP_USERNAME"].present?
    config.action_mailer.delivery_method = :smtp
    config.action_mailer.raise_delivery_errors = true
    config.action_mailer.smtp_settings = {
      address: ENV.fetch("SMTP_ADDRESS", "email-smtp.eu-west-2.amazonaws.com"),
      port: 587,
      user_name: ENV["SMTP_USERNAME"],
      password: ENV["SMTP_PASSWORD"],
      authentication: :login,
      enable_starttls: :always
    }
  else
    config.action_mailer.delivery_method = :test
  end

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation cannot be found).
  config.i18n.fallbacks = true

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Only use :id for inspections in production.
  config.active_record.attributes_for_inspect = [ :id ]

  # The allowed hosts (the app's and the profiles') are set from APP_HOST and
  # PROFILE_HOST in config/initializers/00_glitterbox_hosts.rb.
  #
  # Northflank's health checks call /up on the container's own IP address,
  # which isn't one of them, so let /up through.
  config.host_authorization = { exclude: ->(request) { request.path == "/up" } }
end
