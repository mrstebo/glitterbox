# Counts a competition's votes with the same rules as upvotes (see VoteRules),
# with two differences:
#
# - an account has to have been made TRUSTED_BEFORE voting opened, not just be
#   a few days old by now, so accounts made to vote never count;
# - nothing fades: a pick on the first day is worth the same as one on the last.
class CompetitionCount
  TRUSTED_BEFORE = 3.days

  REASONS = {
    new_account: "Their account was made less than #{TRUSTED_BEFORE.inspect} before voting opened",
    not_in_good_standing: "They aren't in good standing",
    owners_ip: "Signed in from the same place as the entry's owner",
    shared_ip: "Signed in from the same place as another voter"
  }.freeze

  Vote = Data.define(:vote, :reason) do
    def counted? = reason.nil?
  end

  def initialize(competition)
    @competition = competition
    @votes = competition.votes.includes(voter: :user, entry: :profile).to_a
  end

  # { entry id => votes that count }
  def counted = by_entry.transform_values { |votes| votes.count(&:counted?) }

  # Every vote for every entry, with the reason it doesn't count (if it doesn't).
  def by_entry
    @by_entry ||= @votes.group_by(&:competition_entry_id).transform_values do |votes|
      votes = votes.sort_by(&:updated_at).reverse
      reasons = rules.reasons(votes, owner_user_id: votes.first.entry.profile.user_id)
      votes.map { Vote.new(vote: it, reason: reasons[it]) }
    end
  end

  private
    def rules
      @rules ||= VoteRules.new(@votes, owner_user_ids: @votes.map { it.entry.profile.user_id },
        trusted_since: @competition.voting_opens_at - TRUSTED_BEFORE, now: @competition.voting_closes_at)
    end
end
