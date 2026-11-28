# The app's Content Security Policy. Public profiles have a much stricter one of
# their own (see PublicProfilesController).
# https://guides.rubyonrails.org/security.html#content-security-policy-header

Rails.application.configure do
  profiles = "*.#{config.x.profile_host}:*"

  config.content_security_policy do |policy|
    policy.default_src :self
    policy.script_src :self
    policy.style_src :self
    policy.img_src :self, :https, :data, profiles
    policy.font_src :self, :data
    policy.connect_src :self
    policy.object_src :none
    policy.base_uri :none
    policy.frame_ancestors :none

    # The editor's live preview: a form posting into an iframe on the preview host.
    policy.frame_src profiles
    policy.form_action :self, profiles

    if Rails.env.development?
      # Vite's dev server injects <style> tags for hot reloading, and talks to the
      # page over a websocket. Neither happens in production, where the CSS is a file.
      policy.style_src :self, :unsafe_inline
      policy.connect_src :self, "ws://#{config.x.app_host}:#{ViteRuby.config.port}"
    end
  end
end
