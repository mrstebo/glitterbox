# Something on a profile that needs, or needed, a decision: a new picture the
# classifier wasn't sure about, some text it thought was nasty, or a profile
# somebody reported. People decide the open ones in the moderation queue.
class ModerationCase < ApplicationRecord
  SUBJECTS = %w[avatar about_me display_name interests profile bulletin].freeze
  SOURCES = %w[classifier report block_list].freeze

  # What a moderator can do, and what each one does to the profile.
  ACTIONS = {
    "approve" => "Looks fine",
    "hide_avatar" => "Hide the picture",
    "hide_about_me" => "Hide the About me",
    "hide_display_name" => "Hide the display name",
    "hide_interests" => "Hide the interests",
    "hide_bulletin" => "Hide the bulletin",
    "suspend" => "Suspend the profile",
    "dismiss" => "Nothing to do"
  }.freeze

  belongs_to :profile
  # A case about one bulletin, rather than the profile itself.
  belongs_to :bulletin, optional: true
  has_many :reports, dependent: :delete_all
  has_many :actions, -> { order(:created_at) }, class_name: "ModerationAction", dependent: :delete_all
  has_one :appeal, dependent: :delete

  validates :subject, inclusion: { in: SUBJECTS }
  validates :source, inclusion: { in: SOURCES }

  scope :waiting, -> { where(state: "open") }
  scope :closed, -> { where(state: "closed") }

  def waiting? = state == "open"
  def picture = blob_id && ActiveStorage::Blob.find_by(id: blob_id)

  # Applies a decision to the profile, closes the case, and writes it in the
  # log. moderator is nil when the classifier (or the block list) decided.
  def decide!(action, moderator:, reason:)
    raise ArgumentError, "unknown action #{action}" unless ACTIONS.key?(action)

    transaction do
      outcome = apply(action)
      update!(state: "closed", outcome:, reason: reason.presence || self.reason, closed_at: Time.current)
      actions.create!(moderator:, action:, reason:)
      appeal&.decided!(outcome) if appeal && appeal.decided_at.nil?
    end
  end

  # Things the owner can ask a person to look at again.
  def appealable? = !waiting? && %w[hidden suspended].include?(outcome) && appeal.nil?

  # Who decided last: a person, or the machine?
  def decided_by_a_person? = actions.last&.moderator_id.present?

  private
    def apply(action)
      case action
      when "approve"
        show_subject
        "approved"
      when "suspend"
        profile.update_column(:suspended_at, Time.current)
        "suspended"
      when "dismiss"
        "dismissed"
      when "hide_bulletin"
        bulletin&.hide!
        "hidden"
      else
        part = action.delete_prefix("hide_")
        part == "avatar" ? hide_picture : profile.hide!(part)
        "hidden"
      end
    end

    # Approving undoes whatever this case had hidden, and a held picture goes live.
    def show_subject
      profile.update_column(:suspended_at, nil) if outcome == "suspended"
      if subject == "avatar" && (blob = picture) && profile.avatar.blob != blob
        profile.avatar.attach(blob)
        profile.pending_avatar.detach if profile.pending_avatar.attached? && profile.pending_avatar.blob == blob
      end
      profile.show!(subject) if Profile::HIDEABLE.include?(subject)
      bulletin&.show! if subject == "bulletin"
    end

    # A held picture just stays unpublished. A live one is hidden.
    def hide_picture
      if profile.pending_avatar.attached? && profile.pending_avatar.blob.id == blob_id
        profile.pending_avatar.detach # the picture itself is kept, in case of an appeal
      else
        profile.hide!("avatar")
      end
    end
end
