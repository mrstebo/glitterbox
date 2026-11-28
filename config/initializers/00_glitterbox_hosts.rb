# Where things live. The app (sign in, the editor) is on one host, and every
# profile gets its own subdomain of a *different* host:
#
#   app:      glitterbox.localhost
#   profiles: stebo.glitterbox-profiles.localhost
#
# Browsers resolve *.localhost to this machine, so there's nothing to set up.
# Tests use .test, which is reserved for exactly this. Both can be overridden
# with environment variables when we deploy.
Rails.application.configure do
  app_host, profile_host =
    if Rails.env.test?
      %w[glitterbox.test glitterbox-profiles.test]
    else
      %w[glitterbox.localhost glitterbox-profiles.localhost]
    end

  config.x.app_host = ENV.fetch("APP_HOST", app_host)
  config.x.profile_host = ENV.fetch("PROFILE_HOST", profile_host)

  # Host checking is off in tests, so only switch it on elsewhere.
  unless Rails.env.test?
    config.hosts << config.x.app_host
    config.hosts << /([a-z0-9-]+\.)?#{Regexp.escape(config.x.profile_host)}/
  end
end
