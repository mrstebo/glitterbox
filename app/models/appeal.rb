# The owner asking a person to look again at something that was hidden. The
# case goes back into the queue, marked as an appeal.
class Appeal < ApplicationRecord
  belongs_to :moderation_case

  validates :note, length: { maximum: 1_000 }

  # The moderator's new decision either overturns the old one or upholds it.
  def decided!(outcome)
    update!(outcome: outcome == "approved" ? "overturned" : "upheld", decided_at: Time.current)
  end
end
