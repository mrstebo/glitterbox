# Profiles live on their own host: stebo.glitterbox-profiles.localhost, not the
# app's glitterbox.localhost. Because it's a different host, the browser never
# sends the app's cookies there, and the same-origin policy stops a profile page
# reading anything from the app. This module knows how those hosts look.
module ProfileHost
  # Previews get their own subdomain, so an unsaved preview can never be shown
  # at somebody's real profile address.
  PREVIEW = "preview"

  module_function

  def domain
    Rails.configuration.x.profile_host
  end

  # Used as a routing constraint: does this request belong to a profile host?
  def matches?(request)
    request.host.end_with?(".#{domain}")
  end

  def subdomain(request)
    request.host.delete_suffix(".#{domain}")
  end

  def url(subdomain, request, path = "/")
    port = [ 80, 443 ].include?(request.port) ? "" : ":#{request.port}"
    "#{request.protocol}#{subdomain}.#{domain}#{port}#{path}"
  end

  # A profile's picture, served from their own profile host (or nil).
  def avatar_url(profile, request)
    return unless (avatar = profile.visible_avatar)

    url(profile.username, request, "/avatars/#{profile.username}?v=#{avatar.blob.id}")
  end

  # A page on the app's own host (glitterbox.localhost), for links from a profile.
  def app_url(request, path = "/")
    port = [ 80, 443 ].include?(request.port) ? "" : ":#{request.port}"
    "#{request.protocol}#{Rails.configuration.x.app_host}#{port}#{path}"
  end

  # Routing constraint for the preview host.
  module Preview
    module_function

    def matches?(request)
      ProfileHost.matches?(request) && ProfileHost.subdomain(request) == PREVIEW
    end
  end
end
