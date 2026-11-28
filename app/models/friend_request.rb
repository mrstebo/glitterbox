# A request from one profile to another, waiting for an answer.
class FriendRequest < ApplicationRecord
  belongs_to :requester, class_name: "Profile"
  belongs_to :recipient, class_name: "Profile"

  validates :recipient_id, uniqueness: { scope: :requester_id, message: "already has a friend request from you" }
  validate :not_to_yourself
  validate :not_already_friends

  # Asks someone to be your friend. If they've already asked you, there's no
  # need to wait: you're friends now. Returns :sent or :accepted.
  def self.send_from!(requester, recipient)
    if (theirs = find_by(requester: recipient, recipient: requester))
      theirs.accept!
      :accepted
    else
      create!(requester:, recipient:)
      :sent
    end
  end

  def accept!
    transaction do
      Friendship.create_between!(requester, recipient)
      destroy!
    end
  end

  private
    def not_to_yourself
      errors.add(:recipient, "can't be you") if requester_id == recipient_id
    end

    def not_already_friends
      errors.add(:recipient, "is already your friend") if requester&.friends_with?(recipient)
    end
end
