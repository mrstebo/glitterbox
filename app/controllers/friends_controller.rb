class FriendsController < InertiaController
  def index
    render inertia: "friends/index", props: {
      incoming: me.incoming_friend_requests.includes(:requester).map { request_props(it, it.requester) },
      outgoing: me.outgoing_friend_requests.includes(:recipient).map { request_props(it, it.recipient) },
      friends: me.friends.order(:username).map { person(it) },
      # Only loaded when the search box asks for it, with a partial reload.
      search_results: InertiaRails.optional { search(params[:q].to_s) },
      # Friends of friends. Inertia sends the page without them, then asks for
      # them straight away, so a slow graph query doesn't hold the page up.
      suggestions: InertiaRails.defer { suggestions }
    }
  end

  # Unfriending: both directions go, and each leaves the other's Top 8.
  def destroy
    friend = me.friends.find_by!(username: params[:username])
    Friendship.end_between!(me, friend)
    redirect_to friends_path, notice: "You and #{friend.display_name_text} aren't friends any more."
  end

  private
    def me = Current.user.profile

    def person(profile)
      {
        username: profile.username,
        display_name: profile.display_name_text,
        name: profile.display_name_rich,
        profile_url: ProfileHost.url(profile.username, request),
        avatar_url: ProfileHost.avatar_url(profile, request)
      }
    end

    def request_props(friend_request, other)
      person(other).merge(id: friend_request.id)
    end

    def suggestions
      FriendGraph.suggestions(me).map do |suggestion|
        person(suggestion.profile).merge(
          mutual_count: suggestion.mutual_count,
          mutual_friends: suggestion.mutual_friends.map(&:display_name_text)
        )
      end
    end

    def search(query)
      query = query.strip.downcase
      return [] if query.length < 2

      friend_ids = me.friends.ids
      asked = me.outgoing_friend_requests.pluck(:recipient_id)
      asked_me = me.incoming_friend_requests.pluck(:requester_id)

      Profile.where("username LIKE ?", "#{Profile.sanitize_sql_like(query)}%").where.not(id: me.id).order(:username).limit(10).map do |profile|
        status = if friend_ids.include?(profile.id) then "friend"
        elsif asked.include?(profile.id) then "requested"
        elsif asked_me.include?(profile.id) then "asked_you"
        else "none"
        end
        person(profile).merge(status:)
      end
    end
end
