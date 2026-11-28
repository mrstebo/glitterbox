# One direction of a friendship. Every friendship is two rows, A→B and B→A,
# written and removed together, so "who are my friends?" is a plain lookup on
# profile_id. These class methods are the only way to change them.
class Friendship < ApplicationRecord
  belongs_to :profile
  belongs_to :friend, class_name: "Profile"

  def self.create_between!(one, other)
    transaction do
      create!(profile: one, friend: other)
      create!(profile: other, friend: one)
    end
  end

  # Both rows go, and each person leaves the other's Top 8.
  def self.end_between!(one, other)
    transaction do
      where(profile: one, friend: other).or(where(profile: other, friend: one)).delete_all
      TopFriend.where(profile: one, friend: other).or(TopFriend.where(profile: other, friend: one)).delete_all
    end
  end
end
