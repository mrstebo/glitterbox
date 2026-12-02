# One person saying "I like this profile". Everyone gets one per profile (the
# unique index makes sure), and never for their own. How much each one counts
# towards the home page's favourites is up to Ranking.
class Upvote < ApplicationRecord
  belongs_to :voter, class_name: "Profile"
  belongs_to :profile, counter_cache: true

  validates :profile_id, uniqueness: { scope: :voter_id, message: "already has your upvote" }
  validate :not_for_yourself

  # Work out the profile's new score straight away. Everyone else's scores fade
  # on the recurring RankingJob.
  after_commit -> { RankingJob.perform_later(profile_id) }

  private
    def not_for_yourself
      errors.add(:base, "You can't upvote your own profile") if voter_id && voter_id == profile_id
    end
end
