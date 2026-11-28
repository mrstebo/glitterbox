class Profile < ApplicationRecord
  # Usernames become subdomains later on (stebo.glitterbox-profiles…), so they
  # follow the rules for a DNS label: 3–30 letters, numbers and dashes, and no
  # dash at either end.
  USERNAME_FORMAT = /\A[a-z0-9][a-z0-9-]{1,28}[a-z0-9]\z/
  RESERVED_USERNAMES = %w[admin api app assets glitterbox help mail support www].freeze

  belongs_to :user

  normalizes :username, with: ->(username) { username.strip.downcase }
  normalizes :display_name, with: ->(name) { name.strip }

  validates :username, presence: true,
    uniqueness: true,
    format: { with: USERNAME_FORMAT, message: "can only use letters, numbers and dashes (3 to 30 of them)" },
    exclusion: { in: RESERVED_USERNAMES, message: "is already taken" }
  validates :display_name, presence: true, length: { maximum: 40 }
  validates :about_me, length: { maximum: 5_000 }

  def to_param = username
end
