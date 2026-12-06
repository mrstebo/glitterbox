# The colours, font and background pattern a person picks for their profile.
#
# Everything here is an allowlist. The only free-form values are colours, and
# those must be a #rrggbb hex value. The font and pattern are keys from a fixed
# list, and the CSS for each one lives in our stylesheet, not in the database.
class ProfileTheme
  include ActiveModel::Model
  include ActiveModel::Attributes

  COLOUR_FORMAT = /\A#\h{6}\z/

  FONTS = {
    "comic" => "Comic Sans",
    "impact" => "Impact",
    "typewriter" => "Typewriter",
    "serif" => "Serif",
    "rounded" => "Rounded",
    "system" => "Plain and simple"
  }.freeze

  PATTERNS = {
    "plain" => "Plain",
    "starfield" => "Starfield",
    "glitter" => "Glitter",
    "checkerboard" => "Checkerboard",
    "stripes" => "Stripes",
    "sunset" => "Sunset grid"
  }.freeze

  # Patterns for dressing up: each one can only be picked while a competition
  # with its theme is running (see Competition::THEMES and Profile). Once
  # picked, it stays as long as you like.
  SEASONAL_PATTERNS = {
    "cobwebs" => "Cobwebs",
    "snowfall" => "Snowfall",
    "hearts" => "Hearts",
    "sunshine" => "Sunshine",
    "confetti" => "Confetti"
  }.freeze

  # Patterns you earn, and keep for good: only founders, who entered the launch
  # competition, can pick these (see Profile#founder?).
  PERK_PATTERNS = {
    "founder" => "Founder gold"
  }.freeze

  ALL_PATTERNS = PATTERNS.merge(SEASONAL_PATTERNS, PERK_PATTERNS).freeze

  COLOURS = %i[accent text background].freeze

  attribute :accent, :string, default: "#ff00ff"
  attribute :text, :string, default: "#f4f0ff"
  attribute :background, :string, default: "#14002a"
  attribute :font, :string, default: "comic"
  attribute :pattern, :string, default: "plain"

  validates(*COLOURS, format: { with: COLOUR_FORMAT, message: "must be a colour like #ff00ff" })
  validates :font, inclusion: { in: FONTS.keys, message: "isn't one of the fonts" }
  validates :pattern, inclusion: { in: ALL_PATTERNS.keys, message: "isn't one of the patterns" }

  # Builds a theme from stored or submitted values, ignoring any keys we don't know.
  def self.load(values)
    new(values.to_h.stringify_keys.slice(*attribute_names))
  end

  COLOURS.each do |colour|
    define_method(:"#{colour}=") { |value| super(value.to_s.strip.downcase) }
  end

  def to_h = attributes

  def seasonal? = SEASONAL_PATTERNS.key?(pattern)
  def perk? = PERK_PATTERNS.key?(pattern)

  # The seasonal patterns that can be picked right now, and the competition each is for.
  def self.unlocked_patterns(now = Time.current)
    Competition.running(now).order(:voting_closes_at).each_with_object({}) do |competition, unlocked|
      unlocked[competition.pattern] ||= competition
    end
  end

  # The custom properties for the profile's style attribute. Only call this on a
  # valid theme: then every value is a hex colour, and nothing else can get in.
  def css_variables
    COLOURS.to_h { |colour| [ "--profile-#{colour}", public_send(colour) ] }
  end
end
