# What the home page needs to draw a little card for a profile, in the
# profile's own colours. The card is drawn live from the profile, so it's
# always up to date: no screenshots to take, store or keep fresh.
class ProfileCard
  # voted: the profiles the person looking has upvoted, or nil if they aren't signed in.
  # founders: Profile.founder_places, worked out once for a page of cards.
  def initialize(profile, request, voted: nil, me: nil, founders: {})
    @profile = profile
    @request = request
    @voted = voted
    @me = me
    @founder = founders.key?(profile.id) ? FOUNDER_BADGES.fetch(founders[profile.id], "🚀") : nil
  end

  FOUNDER_BADGES = { 1 => "🥇", 2 => "🥈", 3 => "🥉" }.freeze

  def to_h
    theme = @profile.theme.valid? ? @profile.theme : ProfileTheme.new
    {
      username: @profile.username,
      name: @profile.display_name_rich,
      profile_url: ProfileHost.url(@profile.username, @request),
      avatar_url: ProfileHost.avatar_url(@profile, @request),
      mood: @profile.mood.presence && { name: @profile.mood, emoji: Profile::MOODS[@profile.mood] },
      playing: @profile.now_playing.present?,
      # Colours are hex values that passed validation. They're set as CSS
      # custom properties by the browser (see ProfileCard.vue), never pasted into HTML.
      theme: { accent: theme.accent, text: theme.text, background: theme.background, font: theme.font, pattern: theme.pattern },
      # 🚀 for a founder, or a medal for the launch's top three (see Profile#founder?).
      founder: @founder,
      upvotes: @profile.upvotes_count,
      # true or false for someone signed in (and nil on their own card), nil for everyone else.
      voted: (@voted.include?(@profile.id) if @voted && @profile != @me),
      joined_at: @profile.created_at&.iso8601,
      updated_at: @profile.updated_at&.iso8601
    }
  end

  # A competition entry as a card: drawn from its snapshot, and linking to the
  # entry (on the entrant's profile host), not their profile as it is now.
  def self.for_entry(entry, request)
    new(entry.as_profile, request).to_h.merge(
      profile_url: ProfileHost.url(entry.profile.username, request, entry.path),
      avatar_url: entry.picture_path && ProfileHost.url(entry.profile.username, request, entry.picture_path),
      upvotes: 0,
      updated_at: entry.updated_at.iso8601
    )
  end
end
