# How the home page's favourites are worked out from upvotes.
#
# Each upvote is worth 1 the moment it's given, and half as much every week
# after: 0.5 after a week, 0.25 after two. A profile's score is what its votes
# are worth today, added up. A profile has to keep being liked to stay near the
# top, and a new one can overtake an old favourite.
#
# Not every vote counts. They're all kept, and the person who gave one still
# sees it, but these are worth nothing:
#
# - votes from accounts less than TRUSTED_AFTER old, so making a pile of new
#   accounts doesn't help straight away;
# - votes from people who aren't in good standing (suspended, or with parts of
#   their profile hidden by moderation);
# - votes from somewhere the profile's owner has signed in from, which is
#   most likely the owner voting for themselves from a second account;
# - all but one of the votes from people who've signed in from the same place
#   as each other. A family or a school sharing a connection loses a few
#   votes; a sock-puppet farm loses nearly all of them.
class Ranking
  HALF_LIFE = 7.days
  # After eight half-lives a vote is worth less than 0.004, so stop counting it,
  # and forget where it came from.
  WINDOW = 8 * HALF_LIFE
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
    owners_ips = ips_of(owners[profile_id])

    reasons = upvotes.to_h do |upvote|
      reason =
        if upvote.voter.user.created_at > @now - TRUSTED_AFTER then :new_account
        elsif !in_good_standing.include?(upvote.voter_id) then :not_in_good_standing
        elsif ips_of(upvote.voter.user_id).intersect?(owners_ips) then :owners_ip
        end
      [ upvote, reason ]
    end

    # Of the votes left, people who share somewhere they've signed in from
    # count once between them: the newest vote in each group.
    groups(upvotes.select { reasons[it].nil? }).each do |group|
      group.drop(1).each { reasons[it] = :shared_ip }
    end

    upvotes.map do |upvote|
      reason = reasons[upvote]
      Vote.new(upvote:, worth: reason ? 0 : worth(upvote), reason:)
    end
  end

  # What a vote is worth today, before anything else is taken into account.
  def worth(upvote) = 0.5**((@now - upvote.created_at) / HALF_LIFE)

  private
    # Groups votes whose voters share an IP address, directly or through each
    # other (A and B share one, B and C share another: all three are a group).
    # A small union-find, keeping each group in the order it was given.
    def groups(upvotes)
      parent = upvotes.index_with { it }
      find = ->(vote) { parent[vote] == vote ? vote : (parent[vote] = find.(parent[vote])) }

      upvotes.each_with_object({}) do |upvote, first_seen|
        ips_of(upvote.voter.user_id).each do |ip|
          if (other = first_seen[ip])
            a, b = find.(upvote), find.(other)
            parent[a] = b unless a == b
          else
            first_seen[ip] = upvote
          end
        end
      end

      upvotes.group_by { find.(it) }.values
    end

    def owners
      @owners ||= Profile.where(id: @upvotes.map(&:profile_id).uniq).pluck(:id, :user_id).to_h
    end

    def in_good_standing
      @in_good_standing ||= Profile.in_good_standing.where(id: @upvotes.map(&:voter_id).uniq).pluck(:id).to_set
    end

    # Everywhere someone has signed in or voted from: their sessions (which go
    # when they sign out) and their recent upvotes.
    def ips_of(user_id)
      @ips ||= begin
        users = @upvotes.map { it.voter.user_id } | owners.values
        pairs = Session.where(user_id: users).where.not(ip_address: nil).distinct.pluck(:user_id, :ip_address) +
          Upvote.joins(:voter).where(profiles: { user_id: users }, created_at: (@now - WINDOW)..)
            .where.not(ip_address: nil).distinct.pluck("profiles.user_id", :ip_address)
        pairs.group_by(&:first).transform_values { it.map(&:last).to_set }
      end
      @ips.fetch(user_id, Set.new)
    end
end
