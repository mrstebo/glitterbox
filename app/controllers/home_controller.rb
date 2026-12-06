class HomeController < InertiaController
  allow_unauthenticated_access

  RANDOM = 12
  SECTION = 6

  def index
    render inertia: "home/index", props: {
      # A different dozen every time. Shuffle asks for just this prop again.
      # A competition that's on, for the banner.
      competition: -> { (c = Competition.running.order(:voting_closes_at).first) && { slug: c.slug, title: c.title, emoji: c.theme_details[:emoji], phase: c.phase } },
      # Liked the most lately (see Ranking).
      favourites: -> { cards(Profile.on_home.where("upvote_score > 0").order(upvote_score: :desc, upvotes_count: :desc).limit(SECTION)) },
      random: -> { cards(Profile.on_home.order(Arel.sql("RANDOM()")).limit(RANDOM)) },
      newest: -> { cards(newest) },
      updated: -> { cards(Profile.on_home.where.not(id: newest.ids).order(updated_at: :desc).limit(SECTION)) },
      friends: -> { friends && cards(friends) },
      announcements: -> { Announcement.current.limit(3).map { { id: it.id, title: it.title, body_html: it.body_html, starts_at: it.starts_at.iso8601 } } },
      # One profile in the spotlight: the favourite right now, or Daisy.
      featured: -> { (f = featured) && ProfileCard.new(f, request, voted:, me:, founders:).to_h.merge(about: f.hidden?(:about_me) ? nil : about_text(f)) },
      me: -> { me && hello(me) },
      bulletins: -> { me && bulletins }
    }
  end

  private
    def featured
      Profile.on_home.where("upvote_score > 0").order(upvote_score: :desc).first || Profile.on_home.find_by(username: Profile::FIRST_FRIEND)
    end

    def about_text(profile) = Nokogiri::HTML5.fragment(AboutMeSanitizer.call(profile.about_me.to_s)).text.squish.truncate(160)

    # The "Hello, you!" box: only ever your own numbers.
    def hello(profile)
      {
        username: profile.username,
        name: profile.display_name_rich,
        avatar_url: ProfileHost.avatar_url(profile, request),
        profile_url: ProfileHost.url(profile.username, request),
        views: profile.views_count,
        friends: profile.friends.count,
        friend_requests: profile.incoming_friend_requests.count,
        notices: profile.moderation_cases.closed.where(outcome: %w[hidden suspended]).where(updated_at: 30.days.ago..).count,
        founder: profile.founder?
      }
    end

    def bulletins
      Bulletin.for(me).includes(profile: { avatar_attachment: :blob }).limit(20).map do |bulletin|
        author = bulletin.profile
        { id: bulletin.id, body: bulletin.body, at: bulletin.created_at.iso8601, mine: author == me, state: bulletin.state,
          author: { username: author.username, name: author.display_name_rich, profile_url: ProfileHost.url(author.username, request),
                    avatar_url: ProfileHost.avatar_url(author, request) } }
      end
    end

    def newest = Profile.on_home.order(created_at: :desc).limit(SECTION)

    def me
      return @me if defined?(@me)

      @me = resume_session&.user&.profile
    end

    # Your friends, opted in or not: this is only shown to you.
    def friends
      return unless me

      @friends ||= me.friends.in_good_standing.order(updated_at: :desc).limit(SECTION)
    end

    def cards(profiles)
      profiles.includes(avatar_attachment: :blob).map { ProfileCard.new(it, request, voted:, me:, founders:).to_h }
    end

    def founders
      @founders ||= Profile.founder_places
    end

    # Which profiles you've upvoted, so the cards can say.
    def voted
      return unless me

      @voted ||= me.given_upvotes.pluck(:profile_id).to_set
    end
end
