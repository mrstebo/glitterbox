class HomeController < InertiaController
  allow_unauthenticated_access

  RANDOM = 12
  SECTION = 6

  def index
    render inertia: "home/index", props: {
      # A different dozen every time. Shuffle asks for just this prop again.
      random: -> { cards(Profile.on_home.order(Arel.sql("RANDOM()")).limit(RANDOM)) },
      newest: -> { cards(newest) },
      updated: -> { cards(Profile.on_home.where.not(id: newest.ids).order(updated_at: :desc).limit(SECTION)) },
      friends: -> { friends && cards(friends) }
    }
  end

  private
    def newest = Profile.on_home.order(created_at: :desc).limit(SECTION)

    # Your friends, opted in or not: this is only shown to you.
    def friends
      return unless (me = resume_session&.user&.profile)

      @friends ||= me.friends.in_good_standing.order(updated_at: :desc).limit(SECTION)
    end

    def cards(profiles)
      profiles.includes(avatar_attachment: :blob).map { ProfileCard.new(it, request).to_h }
    end
end
