# A short post to all your friends, shown on their home pages, like a MySpace
# bulletin. It's plain text, and nobody sees it until BulletinCheckJob has run
# it past the text classifier. Friends can report one, and moderators can
# hide it from the queue like anything else.
class Bulletin < ApplicationRecord
  MAX_LENGTH = 1_000
  PER_DAY = 5
  SHOWN_FOR = 14.days
  STATES = %w[checking shown hidden].freeze

  belongs_to :profile
  has_many :moderation_cases, dependent: :destroy

  normalizes :body, with: ->(body) { body.strip }

  validates :body, presence: true, length: { maximum: MAX_LENGTH }
  validates :state, inclusion: { in: STATES }
  validate :not_too_many_today, on: :create

  after_create_commit -> { BulletinCheckJob.perform_later(id) }

  scope :shown, -> { where(state: "shown") }
  scope :recent, ->(now = Time.current) { where(created_at: (now - SHOWN_FOR)..).order(created_at: :desc) }

  # The bulletins someone sees: from their friends who are in good standing,
  # and their own, so they know it went out.
  def self.for(profile)
    shown.recent.where(profile_id: profile.friends.in_good_standing.select(:id)).or(recent.where(profile:))
  end

  def show! = update!(state: "shown")
  def hide! = update!(state: "hidden")
  def shown? = state == "shown"

  private
    def not_too_many_today
      return unless profile && profile.bulletins.where(created_at: 1.day.ago..).count >= PER_DAY

      errors.add(:base, "That's #{PER_DAY} bulletins today. Have a rest, and try again tomorrow!")
    end
end
