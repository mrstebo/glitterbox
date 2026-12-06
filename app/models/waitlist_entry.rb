# Someone waiting for the doors to open, holding a username. It only holds
# the name once they've confirmed their email (so nobody can squat names with
# made-up addresses), and only until a week after the doors open.
#
# It's the least we need to email them once: no IP addresses, no tracking.
# Entries go when that email registers, and they're all cleared a month after
# the doors open (see WaitlistCleanupJob).
class WaitlistEntry < ApplicationRecord
  CONFIRM_WITHIN = 1.day
  KEEP_FOR = 30.days

  # Once confirmed, the link stops working: the token includes confirmed_at.
  generates_token_for(:confirm, expires_in: CONFIRM_WITHIN) { confirmed_at }
  generates_token_for :unsubscribe

  normalizes :email, with: ->(email) { email.strip.downcase }
  normalizes :username, with: ->(username) { username.strip.downcase }

  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :username, presence: true,
    format: { with: Profile::USERNAME_FORMAT, message: "can only use letters, numbers and dashes (3 to 30 of them)" },
    exclusion: { in: Profile::RESERVED_USERNAMES, message: "is already taken" }
  validate :username_is_free

  scope :confirmed, -> { where.not(confirmed_at: nil) }
  scope :unconfirmed, -> { where(confirmed_at: nil) }
  scope :to_notify, -> { confirmed.where(notified_at: nil) }

  def confirmed? = confirmed_at.present?

  def confirm!
    update!(confirmed_at: Time.current) unless confirmed?
  end

  # Is this username held by someone on the waitlist (other than email)?
  def self.holding?(username, except_email: nil)
    return false unless Signups.reservations_held?

    held = confirmed.where(username: username.to_s.strip.downcase)
    held = held.where.not(email: except_email.to_s.strip.downcase) if except_email
    held.exists?
  end

  private
    def username_is_free
      return if username.blank?

      taken = Profile.exists?(username:) || WaitlistEntry.confirmed.where(username:).where.not(id:).exists?
      errors.add(:username, "is already taken") if taken
    end
end
