# Which votes count, for anything people vote on: upvotes (see Ranking) and
# competitions (see CompetitionCount). Every vote is kept; these rules only
# say which ones are worth nothing, and why:
#
# - :new_account: the voter's account was made after trusted_since, so making
#   a pile of new accounts doesn't help straight away;
# - :not_in_good_standing: the voter is suspended, or has parts of their
#   profile hidden by moderation;
# - :owners_ip: the voter has signed in or voted from somewhere the owner of
#   what they voted for has, which is most likely the owner on a second account;
# - :shared_ip: all but one of the votes from people who've signed in or voted
#   from the same place as each other. A family sharing a connection loses a
#   few votes; a sock-puppet farm loses nearly all of them.
#
# A vote is anything with a voter (a Profile, with its user) and a voter_id.
class VoteRules
  # How far back to look for where people have voted from (IP addresses on
  # votes are cleared after this; see Ranking.refresh!).
  WINDOW = 8.weeks

  def initialize(votes, owner_user_ids:, trusted_since:, now: Time.current)
    @voters = votes.map(&:voter).uniq
    @owner_user_ids = owner_user_ids.compact.uniq
    @trusted_since = trusted_since
    @now = now
  end

  # { vote => reason, or nil if it counts }, for the votes for one thing.
  # Give them newest first: in a group sharing a connection, the newest counts.
  def reasons(votes, owner_user_id:)
    owners_ips = ips_of(owner_user_id)

    reasons = votes.to_h do |vote|
      reason =
        if vote.voter.user.created_at > @trusted_since then :new_account
        elsif !in_good_standing.include?(vote.voter_id) then :not_in_good_standing
        elsif ips_of(vote.voter.user_id).intersect?(owners_ips) then :owners_ip
        end
      [ vote, reason ]
    end

    groups(votes.select { reasons[it].nil? }).each do |group|
      group.drop(1).each { reasons[it] = :shared_ip }
    end
    reasons
  end

  private
    # Groups votes whose voters share an IP address, directly or through each
    # other (A and B share one, B and C share another: all three are a group).
    # A small union-find, keeping each group in the order it was given.
    def groups(votes)
      parent = votes.index_with { it }
      find = ->(vote) { parent[vote] == vote ? vote : (parent[vote] = find.(parent[vote])) }

      votes.each_with_object({}) do |vote, first_seen|
        ips_of(vote.voter.user_id).each do |ip|
          if (other = first_seen[ip])
            a, b = find.(vote), find.(other)
            parent[a] = b unless a == b
          else
            first_seen[ip] = vote
          end
        end
      end

      votes.group_by { find.(it) }.values
    end

    def in_good_standing
      @in_good_standing ||= Profile.in_good_standing.where(id: @voters.map(&:id)).pluck(:id).to_set
    end

    # Everywhere someone has signed in or voted from: their sessions (which go
    # when they sign out), and their recent upvotes and competition picks.
    def ips_of(user_id)
      @ips ||= begin
        users = @voters.map(&:user_id) | @owner_user_ids
        recent = ((@now - WINDOW)..)
        pairs = Session.where(user_id: users).where.not(ip_address: nil).distinct.pluck(:user_id, :ip_address) +
          [ Upvote, CompetitionVote ].flat_map do |votes|
            votes.joins(:voter).where(profiles: { user_id: users }, created_at: recent)
              .where.not(ip_address: nil).distinct.pluck("profiles.user_id", :ip_address)
          end
        pairs.group_by(&:first).transform_values { it.map(&:last).to_set }
      end
      @ips.fetch(user_id, Set.new)
    end
end
