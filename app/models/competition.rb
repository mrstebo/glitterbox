# A themed competition: everyone dresses their profile up for Halloween (or
# Christmas, or…), enters it, and Glitterbox picks a winner from the votes.
#
# It moves through its phases by the clock, worked out from its dates:
#
#   upcoming → entries → voting → counting → finished
#
# "counting" is the moment between voting closing and CompetitionJob finishing
# the count (at most five minutes).
class Competition < ApplicationRecord
  # Each theme unlocks a seasonal pattern (see ProfileTheme::SEASONAL_PATTERNS)
  # while its competition is running, and suggests a few palettes to start from.
  # Palettes are [accent, text, background].
  THEMES = {
    "halloween" => { name: "Halloween", emoji: "🎃", pattern: "cobwebs",
                     palettes: [ %w[#ff7a00 #fff3e0 #1a0b00], %w[#9dff57 #f4ffe9 #120a1f], %w[#b14dff #f6ecff #0d0d0d] ] },
    "christmas" => { name: "Christmas", emoji: "🎄", pattern: "snowfall",
                     palettes: [ %w[#ff3b3b #fff6f6 #0c2a1a], %w[#ffd23f #fffbe6 #102040], %w[#7fe0ff #f0fbff #0b1630] ] },
    "valentines" => { name: "Valentine's", emoji: "💘", pattern: "hearts",
                      palettes: [ %w[#ff4d8d #fff0f5 #2b0716], %w[#ff9ecb #ffffff #3a0a2a], %w[#e8174a #fff5f7 #fff0f4] ] },
    "summer" => { name: "Summer", emoji: "☀️", pattern: "sunshine",
                  palettes: [ %w[#ffb000 #fffbe8 #00466b], %w[#ff5f5f #fff6e9 #ffe9b8], %w[#00d1b2 #f0fffc #073b4c] ] },
    # Glitterbox's own launch: a one-off. Everyone who enters it is a founder,
    # with perks they keep for good (see Profile#founder?).
    "launch" => { name: "Launch", emoji: "🚀", pattern: "confetti", launch: true,
                  palettes: [ %w[#ffd23f #fff8e1 #1a0a24], %w[#00ffff #eafcff #0a0a1f], %w[#ff00ff #fff0ff #14002a] ] }
  }.freeze

  LAUNCH_THEMES = THEMES.select { _2[:launch] }.keys.freeze

  PHASES = %w[upcoming entries voting counting finished].freeze

  belongs_to :created_by, class_name: "User", optional: true
  has_many :entries, class_name: "CompetitionEntry", dependent: :destroy
  has_many :votes, class_name: "CompetitionVote", dependent: :delete_all

  normalizes :slug, with: ->(slug) { slug.to_s.strip.downcase.parameterize }

  validates :title, presence: true, length: { maximum: 80 }
  validates :description, length: { maximum: 1_000 }
  validates :slug, presence: true, uniqueness: true, format: { with: /\A[a-z0-9][a-z0-9-]*\z/ }
  validates :theme, inclusion: { in: THEMES.keys, message: "isn't one of the themes" }
  validates :entries_open_at, :voting_opens_at, :voting_closes_at, presence: true
  validate :dates_in_order
  validate :only_one_launch, if: :launch?

  before_validation -> { self.slug = title if slug.blank? && title.present? }

  # Running: open for entries, or for votes.
  scope :running, ->(now = Time.current) { where(entries_open_at: ..now, voting_closes_at: now..) }
  scope :upcoming, ->(now = Time.current) { where(entries_open_at: now..) }
  scope :finished, -> { where.not(finished_at: nil) }
  scope :launch, -> { where(theme: LAUNCH_THEMES) }
  scope :to_count, ->(now = Time.current) { where(finished_at: nil, voting_closes_at: ...now) }

  def to_param = slug

  def phase(now = Time.current)
    if finished_at then "finished"
    elsif now >= voting_closes_at then "counting"
    elsif now >= voting_opens_at then "voting"
    elsif now >= entries_open_at then "entries"
    else "upcoming"
    end
  end

  PHASES.each { |name| define_method(:"#{name}?") { phase == name } }

  def theme_details = THEMES.fetch(theme)
  def pattern = theme_details[:pattern]
  def name_with_emoji = "#{theme_details[:emoji]} #{title}"
  def launch? = LAUNCH_THEMES.include?(theme)

  # Works out the places from the votes that count (see VoteRules), once
  # voting has closed. Ties share a place: two firsts, then a third.
  def count!(now: Time.current)
    raise ArgumentError, "Voting hasn't closed yet" if now < voting_closes_at

    counted = CompetitionCount.new(self).counted
    transaction do
      entries.update_all(votes_counted: 0, place: nil)
      ranked = entries.where(disqualified_at: nil).to_a.map { [ it, counted.fetch(it.id, 0) ] }.select { _2.positive? }.sort_by { -_2 }
      ranked.each do |entry, count|
        place = ranked.index { _2 == count } + 1
        entry.update_columns(votes_counted: count, place: place <= 3 ? place : nil)
      end
      update!(finished_at: finished_at || now)
    end
  end

  private
    def dates_in_order
      return unless entries_open_at && voting_opens_at && voting_closes_at

      errors.add(:voting_opens_at, "must be after entries open") unless voting_opens_at > entries_open_at
      errors.add(:voting_closes_at, "must be after voting opens") unless voting_closes_at > voting_opens_at
    end

    # There's only one launch, so only one set of founders.
    def only_one_launch
      errors.add(:theme, "is a one-off, and Glitterbox has already launched") if Competition.launch.where.not(id:).exists?
    end
end
