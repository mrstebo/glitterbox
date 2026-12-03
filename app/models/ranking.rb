# How the home page's favourites are worked out from upvotes.
#
# Each upvote is worth 1 the moment it's given, and half as much every week
# after: 0.5 after a week, 0.25 after two. A profile's score is what its votes
# are worth today, added up. A profile has to keep being liked to stay near the
# top, and a new one can overtake an old favourite.
#
# Not every vote counts. They're all kept, and the person who gave one still
# sees it, but votes from accounts less than TRUSTED_AFTER old, from people
# who aren't in good standing, and from sock puppets are worth nothing (see
# VoteRules, which competitions use too).
class Ranking
  HALF_LIFE = 7.days
  # After eight half-lives a vote is worth less than 0.004, so stop counting it,
  # and forget where it came from.
  WINDOW = VoteRules::WINDOW
  TRUSTED_AFTER = 3.days

  REASONS = {
    new_account: "Their account is less than #{TRUSTED_AFTER.inspect} old",
    not_in_good_standing: "They aren't in good standing",
    owners_ip: "Signed in from the same place as the profile's owner",
    shared_ip: "Signed in from the same place as another voter"
  }.freeze

  Vote = Data.define(:upvote, :worth, :reason) do
    def counted? = reason.nil?
  end

  # Brings every profile's score up to date. Runs every 15 minutes (see
  # config/recurring.yml), since scores fade even when nobody votes.
  def self.refresh!(now: Time.current)
    ranking = new(Upvote.where(created_at: (now - WINDOW)..), now:)
    scores = ranking.scores

    Profile.transaction do
      Profile.where.not(id: scores.keys).where.not(upvote_score: 0).update_all(upvote_score: 0)
      scores.each { |id, score| Profile.where(id:).update_all(upvote_score: score) }
    end
    Upvote.where(created_at: ...(now - WINDOW)).where.not(ip_address: nil).update_all(ip_address: nil)
    scores
  end

  # Just one profile's score, after someone upvotes it.
  def self.refresh_profile!(profile, now: Time.current)
    score = self.for(profile, now:).score_for(profile.id)
    profile.update_column(:upvote_score, score)
    score
  end

  def self.for(profile, now: Time.current) = new(profile.upvotes.where(created_at: (now - WINDOW)..), now:)

  def initialize(upvotes, now: Time.current)
    @upvotes = upvotes.includes(voter: :user).to_a
    @by_profile = @upvotes.group_by(&:profile_id)
    @now = now
  end

  def profile_ids = @by_profile.keys
  def scores = profile_ids.index_with { score_for(it) }

  def score_for(profile_id) = votes_for(profile_id).sum(&:worth).round(4)

  # Every vote for the profile, with what it's worth and why, newest first.
  def votes_for(profile_id)
    upvotes = @by_profile.fetch(profile_id, []).sort_by(&:created_at).reverse
    reasons = rules.reasons(upvotes, owner_user_id: owners[profile_id])

    upvotes.map do |upvote|
      reason = reasons[upvote]
      Vote.new(upvote:, worth: reason ? 0 : worth(upvote), reason:)
    end
  end

  # What a vote is worth today, before anything else is taken into account.
  def worth(upvote) = 0.5**((@now - upvote.created_at) / HALF_LIFE)

  private
    # Which votes count (see VoteRules): accounts have to be TRUSTED_AFTER old.
    def rules
      @rules ||= VoteRules.new(@upvotes, owner_user_ids: owners.values, trusted_since: @now - TRUSTED_AFTER, now: @now)
    end

    def owners
      @owners ||= Profile.where(id: @upvotes.map(&:profile_id).uniq).pluck(:id, :user_id).to_h
    end
end
