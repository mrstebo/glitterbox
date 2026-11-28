class Profile < ApplicationRecord
  # Usernames become subdomains later on (stebo.glitterbox-profiles…), so they
  # follow the rules for a DNS label: 3–30 letters, numbers and dashes, and no
  # dash at either end.
  USERNAME_FORMAT = /\A[a-z0-9][a-z0-9-]{1,28}[a-z0-9]\z/
  RESERVED_USERNAMES = %w[admin api app assets glitterbox help mail preview support www].freeze

  belongs_to :user

  normalizes :username, with: ->(username) { username.strip.downcase }
  normalizes :display_name, with: ->(name) { name.strip }

  validates :username, presence: true,
    uniqueness: true,
    format: { with: USERNAME_FORMAT, message: "can only use letters, numbers and dashes (3 to 30 of them)" },
    exclusion: { in: RESERVED_USERNAMES, message: "is already taken" }
  validates :display_name, presence: true, length: { maximum: 40 }
  validates :about_me, length: { maximum: 5_000 }
  validate :theme_is_valid

  def to_param = username

  # The theme is stored as JSON, but always read and written as a ProfileTheme,
  # so anything missing falls back to the defaults.
  def theme
    ProfileTheme.load(self[:theme])
  end

  # Merges with the current theme, so changing one value leaves the rest alone.
  def theme=(values)
    self[:theme] = ProfileTheme.load(theme.to_h.merge(values.to_h.stringify_keys)).to_h
  end

  private
    # `theme` builds a new ProfileTheme each time, so validate and read the errors from the same one.
    def theme_is_valid
      current = theme
      return if current.valid?

      current.errors.each { |error| errors.add(:"theme.#{error.attribute}", error.full_message) }
    end
end
