module ProfilesHelper
  # The font and pattern as data attributes (their CSS lives in profile.css).
  # The colours come from theme_stylesheet_path.
  def profile_theme_attributes(profile)
    theme = displayable_theme(profile)
    # The launch's top three shimmer (see profile.css). Only a name from FOUNDER_MEDALS gets in.
    medal = FOUNDER_MEDALS[saved_profile(profile)&.founder_place]
    { class: "glitterbox-profile", data: { font: theme.font, pattern: theme.pattern, founder: medal } }
  end

  # The saved profile behind what's on the page: a competition entry's
  # snapshot and the editor's preview aren't saved, but their owner is.
  def saved_profile(profile)
    return profile.entry.profile if profile.entry
    return profile if profile.persisted?

    Profile.find_by(username: profile.username)
  end

  FOUNDER_MEDALS = { 1 => "gold", 2 => "silver", 3 => "bronze" }.freeze
  FOUNDER_EMOJI = { 1 => "🥇", 2 => "🥈", 3 => "🥉" }.freeze

  # The badge under a founder's name: 🚀 for everyone who entered the launch,
  # and a medal for its top three.
  def founder_badge(profile)
    founder = saved_profile(profile)
    return unless founder&.founder?

    place = founder.founder_place
    title = place ? "#{CompetitionEntriesHelper::PLACES[place]} in Glitterbox's launch competition" : "Entered Glitterbox's launch competition"
    tag.p(class: "founder-badge", data: { medal: FOUNDER_MEDALS[place] }, title:) do
      tag.span(FOUNDER_EMOJI.fetch(place, "🚀"), aria: { hidden: true }) + " Founder"
    end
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

  # The profile's picture on this profile host, or nil. In the editor's preview
  # the profile isn't saved, so it uses the saved profile's picture.
  def avatar_path(profile)
    # A competition entry shows its own copy of the picture.
    return profile.entry.picture_path if profile.entry

    owner = profile.persisted? ? profile : Profile.find_by(username: profile.username)
    return unless (avatar = owner&.visible_avatar)

    "/avatars/#{owner.username}?v=#{avatar.blob.id}"
  end

  private
    # An invalid theme never gets this far, but if one ever did, the page uses
    # the default theme rather than printing it.
    def displayable_theme(profile)
      profile.theme.valid? ? profile.theme : ProfileTheme.new
    end
end
