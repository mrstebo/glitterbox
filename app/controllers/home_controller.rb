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
      friends: -> { friends && cards(friends) }
    }
  end

  private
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
