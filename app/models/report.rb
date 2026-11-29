# Someone saying a profile breaks the rules. Reports collect on one open case
# per profile, so the queue shows "reported 3 times", not three separate cases.
class Report < ApplicationRecord
  REASONS = {
    "spam" => "Spam or adverts",
    "bullying" => "Bullying or harassment",
    "sexual" => "Nudity or sexual content",
    "impersonation" => "Pretending to be someone else",
    "other" => "Something else"
  }.freeze

  belongs_to :moderation_case
  belongs_to :reporter, class_name: "Profile"

  validates :reason, inclusion: { in: REASONS.keys, message: "needs choosing" }
  validates :note, length: { maximum: 1_000 }
  validates :reporter_id, uniqueness: { scope: :moderation_case_id, message: "You've already reported this profile. A moderator will look at it." }
end
