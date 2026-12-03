# Picking an entry in a competition. Like upvotes, it only happens here on the
# app, as a POST with the app's CSRF token: the "Vote for this entry" link on
# an entry only brings you to the confirm page.
class CompetitionVotesController < InertiaController
  rate_limit to: 30, within: 1.hour, only: :create, by: -> { Current.user.id },
    with: -> { redirect_back_or_to competitions_path, alert: "That's a lot of changes of mind! Try again later." }

  before_action :find_entry

  def new
    competition = @entry.competition
    pick = me.competition_votes.find_by(competition:)
    render inertia: "competition_votes/new", props: {
      entry: { id: @entry.id, card: ProfileCard.for_entry(@entry, request) },
      competition: { slug: competition.slug, title: competition.title, emoji: competition.theme_details[:emoji], voting: competition.voting? },
      yours: @entry.profile == me,
      picked: pick&.competition_entry_id == @entry.id,
      # Changing your mind: who you'd picked before.
      instead_of: pick && pick.competition_entry_id != @entry.id ? pick.entry.profile.username : nil
    }
  end

  def create
    CompetitionVote.pick!(me, @entry, ip_address: request.remote_ip)
    redirect_to competition_path(@entry.competition), notice: "Your pick is @#{@entry.profile.username}'s entry. You can change it until voting closes."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to new_competition_vote_path(entry: @entry.id), alert: error.record.errors.full_messages.to_sentence
  end

  private
    def me = Current.user.profile

    def find_entry
      @entry = CompetitionEntry.standing.find(params[:entry])
    end
end
