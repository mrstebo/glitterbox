class Profile < ApplicationRecord
  # Usernames become subdomains later on (stebo.glitterbox-profiles…), so they
  # follow the rules for a DNS label: 3–30 letters, numbers and dashes, and no
  # dash at either end.
  USERNAME_FORMAT = /\A[a-z0-9][a-z0-9-]{1,28}[a-z0-9]\z/
  RESERVED_USERNAMES = %w[admin api app assets glitterbox help mail preview support www].freeze

  MOODS = {
    "nostalgic" => "😌",
    "happy" => "😊",
    "excited" => "🤩",
    "creative" => "🎨",
    "hyper" => "⚡",
    "chilled" => "😎",
    "sleepy" => "😴",
    "curious" => "🤔",
    "emo" => "🎸"
  }.freeze

  # The same headings as MySpace's interests table.
  INTERESTS = {
    "general" => "General",
    "music" => "Music",
    "movies" => "Movies",
    "tv" => "Television",
    "books" => "Books"
  }.freeze

  belongs_to :user

  normalizes :username, with: ->(username) { username.strip.downcase }
  normalizes :display_name, with: ->(name) { name.strip }
  normalizes :now_playing_url, with: ->(url) { url.strip.presence }

  validates :username, presence: true,
    uniqueness: true,
    format: { with: USERNAME_FORMAT, message: "can only use letters, numbers and dashes (3 to 30 of them)" },
    exclusion: { in: RESERVED_USERNAMES, message: "is already taken" }
  validates :display_name, presence: true, length: { maximum: 40 }
  validates :about_me, length: { maximum: 5_000 }
  validate :theme_is_valid
  validates :mood, inclusion: { in: MOODS.keys, message: "isn't one of the moods" }, allow_blank: true
  validate :interests_are_short_enough
  validate :now_playing_is_recognised

  def to_param = username

  # The widget fields, as permitted parameters (used by the editor and the preview).
  def self.widget_params
    [ :mood, :now_playing_url, { interests: INTERESTS.keys, layout: [ :template, { sections: ProfileLayout::SECTIONS.keys.index_with { [] } } ] } ]
  end

  # The theme is stored as JSON, but always read and written as a ProfileTheme,
  # so anything missing falls back to the defaults.
  def theme
    ProfileTheme.load(self[:theme])
  end

  # Merges with the current theme, so changing one value leaves the rest alone.
  def theme=(values)
    self[:theme] = ProfileTheme.load(theme.to_h.merge(values.to_h.stringify_keys)).to_h
  end

  # Plain text under fixed headings. Unknown headings are dropped.
  def interests
    INTERESTS.keys.index_with { |key| self[:interests].to_h[key].to_s }
  end

  def interests=(values)
    values = values.to_h.stringify_keys
    self[:interests] = INTERESTS.keys.index_with { |key| values[key].to_s.strip }.compact_blank
  end

  def now_playing
    NowPlaying.parse(now_playing_url) if now_playing_url.present?
  end

  def layout
    ProfileLayout.load(self[:layout])
  end

  def layout=(values)
    self[:layout] = ProfileLayout.load(values).to_h
  end

  private
    # `theme` builds a new ProfileTheme each time, so validate and read the errors from the same one.
    def theme_is_valid
      current = theme
      return if current.valid?

      current.errors.each { |error| errors.add(:"theme.#{error.attribute}", error.full_message) }
    end

    def interests_are_short_enough
      interests.each do |key, text|
        errors.add(:"interests.#{key}", "#{INTERESTS[key]} is too long (500 characters at most)") if text.length > 500
      end
    end

    def now_playing_is_recognised
      return if now_playing_url.blank? || now_playing

      errors.add(:now_playing_url, "needs to be a YouTube or Spotify link")
    end
end
