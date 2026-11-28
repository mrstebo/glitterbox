module ProfilesHelper
  # The font and pattern as data attributes (their CSS lives in profile.css).
  # The colours come from theme_stylesheet_path.
  def profile_theme_attributes(profile)
    theme = displayable_theme(profile)
    { class: "glitterbox-profile", data: { font: theme.font, pattern: theme.pattern } }
  end

  # A stylesheet that sets the theme's colours. The theme is in the query string,
  # so the same URL always gives the same CSS, and it can be cached forever.
  def theme_stylesheet_path(profile)
    "/theme.css?#{displayable_theme(profile).to_h.to_query}"
  end

  private
    # An invalid theme never gets this far, but if one ever did, the page uses
    # the default theme rather than printing it.
    def displayable_theme(profile)
      profile.theme.valid? ? profile.theme : ProfileTheme.new
    end
end
