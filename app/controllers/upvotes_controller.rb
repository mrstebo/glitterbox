# Upvoting a profile. Like friend requests and reports, it only happens here on
# the app, as a POST with the app's CSRF token: the "Upvote" link on a profile
# only brings you to the confirm page. A profile can't vote on anyone's behalf.
class UpvotesController < InertiaController
  # Per person: plenty for anyone browsing, too few to vote for everybody.
  rate_limit to: 30, within: 1.hour, only: :create, by: -> { Current.user.id },
    with: -> { redirect_back_or_to root_path, alert: "That's a lot of upvotes! Have a break and try again later." }

  before_action :find_profile

  # The confirm page, which the "Upvote" link on a profile lands on.
  def new
    render inertia: "upvotes/new", props: {
      profile: {
        username: @profile.username,
        display_name: @profile.display_name_text,
        name: @profile.display_name_rich,
        profile_url: ProfileHost.url(@profile.username, request),
        avatar_url: ProfileHost.avatar_url(@profile, request),
        upvotes: @profile.upvotes_count
      },
      yourself: @profile == me,
      voted: me.given_upvotes.exists?(profile: @profile),
      # Honest about it: a brand new account's vote is kept, but waits to count.
      counts_from: (Current.user.created_at + Ranking::TRUSTED_AFTER).iso8601
    }
  end

  def create
    me.given_upvotes.create!(profile: @profile, ip_address: request.remote_ip)
    redirect_back_or_to new_upvote_path(username: @profile.username),
      notice: "Thanks for the upvote! #{@profile.display_name_text} will be chuffed. 👍"
  rescue ActiveRecord::RecordInvalid => error
    redirect_back_or_to new_upvote_path(username: @profile.username), alert: error.record.errors.full_messages.to_sentence
  rescue ActiveRecord::RecordNotUnique
    redirect_back_or_to new_upvote_path(username: @profile.username)
  end

  # Taking an upvote back.
  def destroy
    me.given_upvotes.find_by(profile: @profile)&.destroy!
    redirect_back_or_to new_upvote_path(username: @profile.username), notice: "Upvote taken back."
  end

  private
    def me = Current.user.profile

    def find_profile
      @profile = Profile.find_by!(username: params[:username].to_s.downcase)
    end
end
