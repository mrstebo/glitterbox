# One place in someone's Top 8.
class TopFriend < ApplicationRecord
  LIMIT = 8

  belongs_to :profile
  belongs_to :friend, class_name: "Profile"

  validates :position, inclusion: { in: 1..LIMIT }
end
