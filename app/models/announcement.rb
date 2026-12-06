# News from the moderators, on the home page from starts_at until ends_at
# (or for good, with no end). The body is formatted like an About me, and
# cleaned the same way, even though only moderators can write one.
class Announcement < ApplicationRecord
  belongs_to :created_by, class_name: "User", optional: true

  validates :title, presence: true, length: { maximum: 120 }
  validates :body, length: { maximum: 5_000 }
  validates :starts_at, presence: true
  validate :ends_after_it_starts

  scope :current, ->(now = Time.current) { where(starts_at: ..now).where("ends_at IS NULL OR ends_at > ?", now).order(starts_at: :desc) }

  def body_html = AboutMeSanitizer.call(body)

  def current?(now = Time.current) = starts_at <= now && (ends_at.nil? || ends_at > now)

  private
    def ends_after_it_starts
      errors.add(:ends_at, "must be after it starts") if starts_at && ends_at && ends_at <= starts_at
    end
end
