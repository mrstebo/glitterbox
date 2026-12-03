# Someone's entry in a competition: a snapshot of how their profile looked
# when they entered it, so what people vote on can't change under them.
# Their real profile carries on as normal; re-entering (until voting opens)
# takes a new snapshot.
#
# The snapshot has the profile's own words and choices, and a copy of its
# picture (a new file, so changing or deleting the real one doesn't touch it).
# It's shown on the entrant's profile host by CompetitionEntriesController,
# through the same page, sanitiser and CSP as the real thing.
class CompetitionEntry < ApplicationRecord
  class CantEnter < StandardError; end

  SNAPSHOT = %w[username display_name about_me mood interests now_playing_url theme layout].freeze

  belongs_to :competition
  belongs_to :profile
  has_many :votes, class_name: "CompetitionVote", dependent: :delete_all
  has_one_attached :picture

  validates :profile_id, uniqueness: { scope: :competition_id }

  scope :standing, -> { where(disqualified_at: nil) }
  scope :placed, -> { where.not(place: nil).order(:place) }

  # Enters the profile as it looks right now (or takes a new snapshot).
  def self.enter!(competition, profile)
    raise CantEnter, "Entries for #{competition.title} aren't open" unless competition.entries?
    raise CantEnter, "Your profile needs to be in good standing to enter" unless Profile.in_good_standing.exists?(profile.id)
    # Everything in the snapshot must already have been checked by moderation,
    # so nobody can slip something in by entering straight after saving it.
    raise CantEnter, "Your latest changes are still being checked. Try again in a minute!" unless TextCheckJob.checked?(profile)

    entry = competition.entries.find_or_initialize_by(profile:)
    raise CantEnter, "This entry was disqualified" if entry.disqualified_at

    entry.snapshot = snapshot_of(profile)
    entry.copy_picture_from(profile)
    entry.save!
    entry
  end

  def self.snapshot_of(profile)
    profile.attributes.slice(*SNAPSHOT).merge(
      "theme" => profile.theme.to_h,
      "layout" => profile.layout.to_h,
      "top_friends" => profile.top_friends.pluck(:username)
    )
  end

  # A copy of the picture people can see now: the square WebP, as a new file.
  def copy_picture_from(profile)
    if (avatar = profile.visible_avatar)
      picture.attach(io: StringIO.new(avatar.variant(:square).processed.download), filename: "entry.webp", content_type: "image/webp")
    else
      picture.purge_later if picture.attached?
    end
  end

  # The snapshot as a profile that can be shown but never saved.
  def as_profile
    Profile.new(snapshot.slice(*SNAPSHOT)).tap do |snap|
      snap.top_friend_usernames = snapshot["top_friends"].to_a
      snap.entry = self
      snap.readonly!
    end
  end

  def path = "/entries/#{competition.slug}"
  def picture_path = picture.attached? ? "#{path}/picture?v=#{picture.blob.id}" : nil

  def disqualify!(reason) = update!(disqualified_at: Time.current, disqualified_reason: reason, place: nil)
end
