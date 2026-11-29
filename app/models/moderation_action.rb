# One decision, by a moderator or (with no moderator) by the classifier. The
# log is only ever added to: never changed, never deleted.
class ModerationAction < ApplicationRecord
  belongs_to :moderation_case
  belongs_to :moderator, class_name: "User", optional: true

  def readonly? = persisted?
end
