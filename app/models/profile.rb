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

  AVATAR_TYPES = %w[image/jpeg image/png image/webp].freeze
  AVATAR_MAX_SIZE = 5.megabytes

  # A square profile picture. Whatever's uploaded is decoded, resized and saved
  # again as a brand new WebP. keep: :none matters: without it, libvips carries
  # the original's metadata over, including a phone photo's GPS location.
  has_one_attached :avatar do |attachable|
    attachable.variant :square, resize_to_fill: [ 400, 400 ], format: :webp, saver: { keep: :none, quality: 85 }
  end

  after_create :befriend_the_first_friend
  after_save :save_top_friends, if: -> { @top_friend_usernames }
  # Keep the profile's node in the graph database (see FriendGraph) up to date.
  after_create_commit :copy_to_the_graph
  after_update_commit :copy_to_the_graph, if: :saved_change_to_username?
  after_destroy_commit :copy_to_the_graph

  normalizes :username, with: ->(username) { username.strip.downcase }
  # NFC: "é" typed as e plus an accent becomes the single character é, so
  # the same name is always stored the same way.
  normalizes :display_name, with: ->(name) { name.unicode_normalize(:nfc).strip }
  normalizes :now_playing_url, with: ->(url) { url.strip.presence }

  validates :username, presence: true,
    uniqueness: true,
    format: { with: USERNAME_FORMAT, message: "can only use letters, numbers and dashes (3 to 30 of them)" },
    exclusion: { in: RESERVED_USERNAMES, message: "is already taken" }
  validate :display_name_is_ok
  validates :about_me, length: { maximum: 5_000 }
  validate :theme_is_valid
  validates :mood, inclusion: { in: MOODS.keys, message: "isn't one of the moods" }, allow_blank: true
  validate :interests_are_short_enough
  validate :now_playing_is_recognised
  validate :top_friends_are_friends, if: -> { @top_friend_usernames && persisted? }
  validate :avatar_is_a_picture, if: -> { avatar.attached? }

  def to_param = username

  # The widget fields, as permitted parameters (used by the editor and the preview).
  def self.widget_params
    [ :mood, :now_playing_url, { interests: INTERESTS.keys, top_friend_usernames: [], layout: [ :template, { sections: ProfileLayout::SECTIONS.keys.index_with { [] } } ] } ]
  end

  # The name with its Messenger Plus! codes (see DisplayName), and as plain
  # text for places that can't show colours: page titles, buttons, notices.
  def display_name_parsed = DisplayName.new(display_name)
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
      return if current.valid?

      current.errors.each { |error| errors.add(:"theme.#{error.attribute}", error.full_message) }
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

    def avatar_is_a_picture
      if AVATAR_TYPES.exclude?(sniffed_avatar_type)
        errors.add(:avatar, "needs to be a JPEG, PNG or WebP picture")
      elsif avatar.blob.byte_size > AVATAR_MAX_SIZE
        errors.add(:avatar, "needs to be smaller than #{AVATAR_MAX_SIZE / 1.megabyte}MB")
      end
    end

    # Active Storage believes the browser's content type whenever the bytes don't
    # match a known signature (plain text has none), so look at the bytes
    # ourselves, and ignore the name and the declared type.
    def sniffed_avatar_type
      upload = attachment_changes["avatar"]&.attachable
      io = upload.is_a?(Hash) ? upload[:io] : upload
      return avatar.blob.content_type unless io.respond_to?(:read)

      Marcel::MimeType.for(io).tap { io.rewind }
    end

    def copy_to_the_graph
      FriendGraphSyncJob.perform_later(id)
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
