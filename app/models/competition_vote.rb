# Someone's pick in a competition. Everyone gets one per competition (the
# unique index makes sure), and can change it until voting closes. Which
# picks count is up to CompetitionCount.
class CompetitionVote < ApplicationRecord
  belongs_to :competition
  belongs_to :voter, class_name: "Profile"
  belongs_to :entry, class_name: "CompetitionEntry", foreign_key: :competition_entry_id

  validates :voter_id, uniqueness: { scope: :competition_id, message: "already has a pick in this competition" }
  validate :voting_is_open, :not_your_own, :entry_is_standing

  # Picks an entry, or changes your pick to it.
  def self.pick!(voter, entry, ip_address:)
    vote = find_or_initialize_by(competition: entry.competition, voter:)
    vote.update!(entry:, ip_address:)
    vote
  end

  private
    def voting_is_open
      errors.add(:base, "Voting isn't open") unless competition&.voting?
    end

    def not_your_own
      errors.add(:base, "You can't vote for your own entry") if entry && entry.profile_id == voter_id
    end

    def entry_is_standing
      errors.add(:base, "That entry isn't in the competition") if entry && (entry.competition_id != competition_id || entry.disqualified_at)
    end
end
