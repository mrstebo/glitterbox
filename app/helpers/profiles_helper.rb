module ProfilesHelper
  # The attributes that theme a public profile: the font and pattern as data
  # attributes (their CSS lives in profile.css), and the colours as custom
  # properties. An invalid theme never gets this far, but if one ever did, the
  # page falls back to the default theme rather than printing it.
  def profile_theme_attributes(profile)
    theme = profile.theme.valid? ? profile.theme : ProfileTheme.new

    {
      class: "glitterbox-profile",
      data: { font: theme.font, pattern: theme.pattern },
      style: theme.css_variables.map { |name, value| "#{name}: #{value}" }.join("; ")
    }
  end
end
