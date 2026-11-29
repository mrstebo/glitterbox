# Friend requests only happen here, on the app's own host, as a POST with a
# CSRF token. A profile (on its own cookie-less host) can only *link* to the
# confirm page; it can't send a request on anyone's behalf. That's the step
# Samy's worm had to fetch its way around.
class FriendRequestsController < InertiaController
  # Per person, not per IP address: a worm sends requests from lots of people at once.
  rate_limit to: 20, within: 1.hour, only: :create, by: -> { Current.user.id },
    with: -> { redirect_to friends_path, alert: "That's a lot of friend requests. Try again later." }

  # The confirm page, which an "Add as a friend" link on a profile lands on.
  def new
    profile = Profile.find_by!(username: params[:username].to_s.downcase)
    render inertia: "friend_requests/new", props: {
      profile: {
        username: profile.username,
        display_name: profile.display_name_text,
        name: profile.display_name_rich,
        profile_url: ProfileHost.url(profile.username, request),
        # So you can see who you're adding.
        avatar_url: ProfileHost.avatar_url(profile, request)
      },
      status: status_with(profile),
      # How you know them: the friends in between, if you're connected at all.
      connection: InertiaRails.defer { connection_with(profile) }
    }
  end

  def create
    recipient = Profile.find_by!(username: params[:username].to_s.downcase)
    case FriendRequest.send_from!(me, recipient)
    when :accepted then redirect_to friends_path, notice: "#{recipient.display_name_text} had already asked, so you're friends now! 🎉"
    else redirect_to friends_path, notice: "Friend request sent to #{recipient.display_name_text}."
    end
  rescue ActiveRecord::RecordInvalid => error
    redirect_to friends_path, alert: error.record.errors.full_messages.to_sentence
  end

  def accept
    friend_request = me.incoming_friend_requests.find(params[:id])
    friend_request.accept!
    redirect_to friends_path, notice: "You and #{friend_request.requester.display_name_text} are friends now! 🎉"
  end

  def decline
    me.incoming_friend_requests.find(params[:id]).destroy!
    redirect_to friends_path, notice: "Friend request declined."
  end

  # Cancelling a request you sent.
  def destroy
    me.outgoing_friend_requests.find(params[:id]).destroy!
    redirect_to friends_path, notice: "Friend request cancelled."
  end

  private
    def me = Current.user.profile

    def connection_with(profile)
      return if profile == me

      path = FriendGraph.path_between(me, profile)
      path && { steps: path.size - 1, through: path[1..-2].map(&:display_name_rich) }
    end

    def status_with(profile)
      if profile == me then "you"
      elsif me.friends_with?(profile) then "friend"
      elsif me.outgoing_friend_requests.exists?(recipient: profile) then "requested"
      elsif me.incoming_friend_requests.exists?(requester: profile) then "asked_you"
      else "none"
      end
    end
end
