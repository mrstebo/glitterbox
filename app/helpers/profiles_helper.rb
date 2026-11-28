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
    query = displayable_theme(profile).to_h
    friends = profile.top_friends_for_display
    if friends.any?
      query[:friends] = friends.map(&:username).join(",")
      # A friend can change their colours without our URL changing, so include
      # when they last did. A new URL means a fresh stylesheet, despite the long cache.
      query[:v] = friends.map { it.updated_at.to_i }.max
    end
    "/theme.css?#{query.to_query}"
  end

  private
    # An invalid theme never gets this far, but if one ever did, the page uses
    # the default theme rather than printing it.
    def displayable_theme(profile)
      profile.theme.valid? ? profile.theme : ProfileTheme.new
    end
end
