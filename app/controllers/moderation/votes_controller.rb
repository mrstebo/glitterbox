# Profiles whose upvotes look odd: lots of them from new accounts, or from
# the same connection as the owner or each other. Ranking already leaves those
# votes out of the favourites; this is where a person looks at them and
# decides whether it's a family sharing wifi or someone stuffing the box.
#
# Moderators don't see anyone's IP address here, only which votes share one.
class Moderation::VotesController < InertiaController
  before_action { raise ActiveRecord::RecordNotFound unless Current.user.moderator? }

  # Worth a look: at least this many votes that look stuffed, and at least this
  # share of them. (Votes from people who've since been suspended say nothing
  # about the profile they voted for, so they don't make it odd.)
  SUSPICIOUS = %i[new_account owners_ip shared_ip].freeze
  AT_LEAST = 3
  SHARE = 0.2
  SHOWN = 20

  def index
    ranking = Ranking.new(Upvote.where(created_at: (Time.current - Ranking::WINDOW)..))
    odd = ranking.profile_ids.filter_map do |id|
      votes = ranking.votes_for(id)
      left_out = votes.reject(&:counted?)
      suspicious = left_out.count { SUSPICIOUS.include?(it.reason) }
      [ id, votes, left_out ] if suspicious >= AT_LEAST && suspicious >= votes.size * SHARE
    end
    odd = odd.sort_by { -_3.size }.first(SHOWN)
    profiles = Profile.where(id: odd.map(&:first)).includes(avatar_attachment: :blob).index_by(&:id)

    render inertia: "moderation/votes", props: {
      profiles: odd.map { |id, votes, left_out| profile_props(profiles[id], votes, left_out) },
      reasons: Ranking::REASONS,
      trusted_after: Ranking::TRUSTED_AFTER.inspect
    }
  end

  # Throws away the votes for a profile that don't count. They were never in
  # its score, but they'd start counting once those new accounts are older.
  def clear
    profile = Profile.find_by!(username: params[:username])
    left_out = Ranking.for(profile).votes_for(profile.id).reject(&:counted?).map(&:upvote)
    left_out.each(&:destroy!)
    redirect_to moderation_votes_path, notice: "Removed #{left_out.size} #{"upvote".pluralize(left_out.size)} for @#{profile.username}."
  end

  private
    def profile_props(profile, votes, left_out)
      # "Connection A", "Connection B"…: which votes came from the same place, without saying where.
      connections = left_out.filter_map { it.upvote.ip_address }.uniq.each_with_index.to_h { |ip, i| [ ip, "Connection #{("A".ord + i).chr}" ] }
      {
        username: profile.username,
        name: profile.display_name_rich,
        profile_url: ProfileHost.url(profile.username, request),
        avatar_url: ProfileHost.avatar_url(profile, request),
        votes: votes.size,
        counted: votes.count(&:counted?),
        score: profile.upvote_score.round(2),
        left_out: left_out.map(&:reason).tally,
        voters: left_out.map do |vote|
          voter = vote.upvote.voter
          {
            username: voter.username,
            profile_url: ProfileHost.url(voter.username, request),
            joined_at: voter.user.created_at.iso8601,
            voted_at: vote.upvote.created_at.iso8601,
            reason: vote.reason,
            connection: connections[vote.upvote.ip_address]
          }
        end
      }
    end
end
