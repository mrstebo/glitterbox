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

  # Glitterbox's "Tom": everyone's first friend, and #1 in their Top 8.
  FIRST_FRIEND = "daisy"

  belongs_to :user

  # Friendships are stored in both directions, so remove both when a profile goes.
  has_many :friendships, dependent: :delete_all
  has_many :inverse_friendships, class_name: "Friendship", foreign_key: :friend_id, dependent: :delete_all
  has_many :friends, through: :friendships

  has_many :incoming_friend_requests, class_name: "FriendRequest", foreign_key: :recipient_id, dependent: :delete_all
  has_many :outgoing_friend_requests, class_name: "FriendRequest", foreign_key: :requester_id, dependent: :delete_all

  has_many :top_friend_places, -> { order(:position) }, class_name: "TopFriend", dependent: :delete_all
  has_many :top_friend_mentions, class_name: "TopFriend", foreign_key: :friend_id, dependent: :delete_all
  has_many :top_friends, through: :top_friend_places, source: :friend

  # Upvotes this profile has been given, and the ones its owner has given out.
  has_many :upvotes, dependent: :delete_all
  # Destroyed one by one, so the counts on the profiles they were for go down.
  has_many :given_upvotes, class_name: "Upvote", foreign_key: :voter_id, dependent: :destroy

  AVATAR_TYPES = %w[image/jpeg image/png image/webp].freeze
  AVATAR_MAX_SIZE = 5.megabytes

  # A square profile picture. Whatever's uploaded is decoded, resized and saved
  # again as a brand new WebP. keep: :none matters: without it, libvips carries
  # the original's metadata over, including a phone photo's GPS location.
  has_many :moderation_cases, dependent: :destroy

  # Short posts to friends (see Bulletin).
  has_many :bulletins, dependent: :destroy

  # Competitions entered, and the picks made in them.
  has_many :competition_entries, dependent: :destroy
  has_many :competition_votes, foreign_key: :voter_id, dependent: :delete_all

  # Parts of a profile that can be hidden by moderation.
  HIDEABLE = %w[avatar about_me display_name interests].freeze

  has_one_attached :avatar do |attachable|
    attachable.variant :square, resize_to_fill: [ 400, 400 ], format: :webp, saver: { keep: :none, quality: 85 }
  end

  # A new picture waits here until it's been checked (see PictureCheckJob).
  # Nobody but its owner and the moderators sees it until then.
  has_one_attached :pending_avatar do |attachable|
    attachable.variant :square, resize_to_fill: [ 400, 400 ], format: :webp, saver: { keep: :none, quality: 85 }
  end

  after_create :befriend_the_first_friend
  after_save :save_top_friends, if: -> { @top_friend_usernames }
  # Keep the profile's node in the graph database (see FriendGraph) up to date.
  after_create_commit :copy_to_the_graph
  after_update_commit :copy_to_the_graph, if: :saved_change_to_username?
  after_destroy_commit :copy_to_the_graph
  # Check what's been written, in the background (see TextCheckJob).
  after_update_commit :check_the_text, if: -> { saved_change_to_about_me? || saved_change_to_display_name? || saved_change_to_interests? }

  normalizes :username, with: ->(username) { username.strip.downcase }
  # NFC: "é" typed as e plus an accent becomes the single character é, so
  # the same name is always stored the same way.
  normalizes :display_name, with: ->(name) { name.unicode_normalize(:nfc).strip }
  normalizes :now_playing_url, with: ->(url) { url.strip.presence }

  validates :username, presence: true,
    uniqueness: true,
    format: { with: USERNAME_FORMAT, message: "can only use letters, numbers and dashes (3 to 30 of them)" },
    exclusion: { in: RESERVED_USERNAMES, message: "is already taken" }
  validate :username_is_not_reserved, if: :will_save_change_to_username?
  validate :display_name_is_ok
  validates :about_me, length: { maximum: 5_000 }
  validate :theme_is_valid
  validates :mood, inclusion: { in: MOODS.keys, message: "isn't one of the moods" }, allow_blank: true
  validate :interests_are_short_enough
  validate :now_playing_is_recognised
  validate :top_friends_are_friends, if: -> { @top_friend_usernames && persisted? }
  validate :avatar_is_a_picture, if: -> { avatar.attached? }
  validate :pending_avatar_is_a_picture, if: -> { pending_avatar.attached? }

  def to_param = username

  # Set on a competition entry's snapshot (see CompetitionEntry#as_profile).
  attr_accessor :entry

  # Placed entries in finished competitions, newest first.
  def trophies
    competition_entries.placed.joins(:competition).merge(Competition.finished)
      .includes(:competition).order("competitions.finished_at DESC")
  end

  # Every competition entered (and not disqualified from) that's finished,
  # newest first, for the Competitions widget. It's worked out from the
  # entries, so nobody can claim a win they didn't get.
  def competition_history
    competition_entries.standing.joins(:competition).merge(Competition.finished)
      .includes(:competition).order("competitions.finished_at DESC")
  end

  # Founders entered Glitterbox's launch competition, and weren't disqualified.
  # It's the entry itself that makes them a founder, so there's no flag to keep
  # in step: disqualify the entry and the perks go with it.
  def founder_entry
    return @founder_entry if defined?(@founder_entry)

    @founder_entry = competition_entries.standing.joins(:competition).merge(Competition.launch).first
  end

  def founder? = founder_entry.present?

  # 1, 2 or 3 for the launch's top three, once it's been counted.
  def founder_place = founder_entry&.place

  # Every founder's profile id, and their place (nil if they didn't place),
  # in one query, for pages that show lots of profiles.
  def self.founder_places
    CompetitionEntry.standing.joins(:competition).merge(Competition.launch).pluck(:profile_id, :place).to_h
  end

  def reload(...)
    remove_instance_variable(:@founder_entry) if defined?(@founder_entry)
    super
  end

  # Profiles we'd happily show to strangers: not suspended, nothing hidden by
  # moderation, and nothing waiting for a moderator. hidden_parts is a JSON
  # column, so ask SQLite how long the array is (comparing it with [] matches
  # every row, as the moderation post found out).
  scope :in_good_standing, -> {
    where(suspended_at: nil)
      .where("json_array_length(profiles.hidden_parts) = 0")
      .where.not(id: ModerationCase.waiting.select(:profile_id))
  }

  # On the home page: people who've said yes, and are in good standing.
  scope :on_home, -> { in_good_standing.where(show_on_home: true) }

  def hidden?(part) = hidden_parts.include?(part.to_s)
  def suspended? = suspended_at.present?

  # Moderation changes these without running the profile's validations: a
  # decision about one part shouldn't fail because of another.
  def hide!(part) = update_column(:hidden_parts, hidden_parts | [ part.to_s ])
  def show!(part) = update_column(:hidden_parts, hidden_parts - [ part.to_s ])

  # The picture other people can see, if there is one.
  def visible_avatar
    avatar if avatar.attached? && !hidden?(:avatar) && !suspended?
  end

  # The widget fields, as permitted parameters (used by the editor and the preview).
  def self.widget_params
    [ :mood, :now_playing_url, { interests: INTERESTS.keys, top_friend_usernames: [], layout: [ :template, { sections: ProfileLayout::SECTIONS.keys.index_with { [] } } ] } ]
  end

  # The name with its Messenger Plus! codes (see DisplayName), and as plain
  # text for places that can't show colours: page titles, buttons, notices.
  def display_name_parsed = DisplayName.new(hidden?(:display_name) ? username : display_name)
  def display_name_text = display_name_parsed.plain

  # For the app's Vue pages, which draw the same spans (DisplayName.vue).
  def display_name_rich
    name = display_name_parsed
    { plain: name.plain, spans: name.spans.map(&:as_json), letters_split: name.letters_split? }
  end

  def friends_with?(other)
    other.present? && friendships.exists?(friend: other)
  end

  # Replaces the Top 8 with these usernames, in this order. Saved with the profile.
  def top_friend_usernames=(usernames)
    @top_friend_usernames = Array(usernames).map { it.to_s.strip.downcase }.compact_blank.uniq
  end

  # The Top 8 to show: the one being edited (in the editor's preview), or the saved one.
  def top_friends_for_display
    return top_friends.to_a unless @top_friend_usernames

    found = Profile.where(username: @top_friend_usernames).index_by(&:username)
    @top_friend_usernames.filter_map { found[it] }.first(TopFriend::LIMIT)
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
      current.errors.each { |error| errors.add(:"theme.#{error.attribute}", error.full_message) } unless current.valid?
      seasonal_pattern_is_unlocked(current)
      perk_pattern_is_earned(current)
    end

    # A seasonal pattern can only be picked while its competition is running.
    # It's only checked when it changes, so nobody loses theirs when it ends.
    def seasonal_pattern_is_unlocked(current)
      return unless current.seasonal? && current.pattern != ProfileTheme.load(attribute_in_database(:theme)).pattern
      return if ProfileTheme.unlocked_patterns.key?(current.pattern)

      errors.add(:"theme.pattern", "#{ProfileTheme::SEASONAL_PATTERNS[current.pattern]} is only for its competition, and it isn't running")
    end

    # Someone on the waitlist is holding it (see WaitlistEntry), unless it's them.
    def username_is_not_reserved
      return unless WaitlistEntry.holding?(username, except_email: user&.email_address)

      errors.add(:username, "is already taken")
    end

    # A perk pattern is only for founders. Like a seasonal one, it's only
    # checked when it changes.
    def perk_pattern_is_earned(current)
      return unless current.perk? && current.pattern != ProfileTheme.load(attribute_in_database(:theme)).pattern
      return if founder?

      errors.add(:"theme.pattern", "#{ProfileTheme::PERK_PATTERNS[current.pattern]} is only for Glitterbox's founders")
    end

    # The content type comes from the file's actual bytes (Active Storage sniffs
    # them), not from its name or what the browser claimed.
    def display_name_is_ok
      name = display_name_parsed
      # Daisy is allowed to look like Daisy. And a name that's just your own
      # username (what you get when you sign up) can't be anyone else.
      allowed = FIRST_FRIEND if username == FIRST_FRIEND
      problems = name.problems(allow_looking_like: allowed)
      problems -= [ DisplayName::LOOKALIKE_PROBLEM ] if name.plain == username
      problems.each { errors.add(:display_name, it) }
    end

    def avatar_is_a_picture = check_picture(:avatar)
    def pending_avatar_is_a_picture = check_picture(:pending_avatar)

    def check_picture(name)
      if AVATAR_TYPES.exclude?(sniffed_type(name))
        errors.add(:avatar, "needs to be a JPEG, PNG or WebP picture")
      elsif public_send(name).blob.byte_size > AVATAR_MAX_SIZE
        errors.add(:avatar, "needs to be smaller than #{AVATAR_MAX_SIZE / 1.megabyte}MB")
      end
    end

    # Active Storage believes the browser's content type whenever the bytes don't
    # match a known signature (plain text has none), so look at the bytes
    # ourselves, and ignore the name and the declared type.
    def sniffed_type(name)
      upload = attachment_changes[name.to_s]&.attachable
      io = upload.is_a?(Hash) ? upload[:io] : upload
      return public_send(name).blob.content_type unless io.respond_to?(:read)

      Marcel::MimeType.for(io).tap { io.rewind }
    end

    def copy_to_the_graph
      FriendGraphSyncJob.perform_later(id)
    end

    def check_the_text
      TextCheckJob.perform_later(id)
    end

    def befriend_the_first_friend
      return if username == FIRST_FRIEND
      return unless (first_friend = Profile.find_by(username: FIRST_FRIEND))

      Friendship.create_between!(self, first_friend)
      top_friend_places.create!(friend: first_friend, position: 1)
    end

    def top_friends_are_friends
      if @top_friend_usernames.size > TopFriend::LIMIT
        errors.add(:top_friend_usernames, "can only have #{TopFriend::LIMIT} people in it")
      elsif (strangers = @top_friend_usernames - friends.pluck(:username)).any?
        errors.add(:top_friend_usernames, "can only include your friends (#{strangers.join(", ")} isn't one yet)")
      end
    end

    def save_top_friends
      usernames = @top_friend_usernames
      @top_friend_usernames = nil
      found = friends.where(username: usernames).index_by(&:username)

      top_friend_places.delete_all
      usernames.filter_map { found[it] }.first(TopFriend::LIMIT).each.with_index(1) do |friend, position|
        top_friend_places.create!(friend:, position:)
      end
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
