# Checks a new profile picture before anyone else can see it. Until this has
# run, it sits in pending_avatar and the old picture (or the initial) shows.
class PictureCheckJob < ApplicationJob
  queue_as :default

  MIGHT_BE_SEXUAL = "This picture looks like it might be nudity or sexual content, which isn't allowed on Glitterbox."
  BLOCKED = "This picture isn't allowed on Glitterbox."

  def perform(profile_id, blob_id)
    profile = Profile.find_by(id: profile_id)
    # Only the newest upload matters: if they've picked another since, that
    # one has its own job.
    return unless profile&.pending_avatar&.attached? && profile.pending_avatar.blob.id == blob_id

    profile.pending_avatar.blob.open do |file|
      # Known bad pictures first. On a real platform, a match here would also
      # be reported to the authorities, as the law requires.
      fingerprint = Moderation::PictureHash.fingerprint(file.path)
      if BlockedPicture.matching(fingerprint)
        return decide(profile, blob_id, "hide_avatar", BLOCKED, source: "block_list", scores: { "fingerprint" => fingerprint })
      end

      scores = Moderation.classifier.picture(file.path)
      case Moderation::PICTURES.verdict(scores["nsfw"].to_f)
      when :fine
        profile.avatar.attach(profile.pending_avatar.blob)
        profile.pending_avatar.detach
      when :unsure
        profile.moderation_cases.create!(subject: "avatar", source: "classifier", blob_id:, scores:)
      when :bad
        decide(profile, blob_id, "hide_avatar", MIGHT_BE_SEXUAL, source: "classifier", scores:)
      end
    end
  end

  private
    # The machine decides the clear cases. It's logged like any decision, and
    # the owner can ask a person to look again.
    def decide(profile, blob_id, action, reason, source:, scores:)
      profile.moderation_cases.create!(subject: "avatar", source:, blob_id:, scores:, reason:)
        .decide!(action, moderator: nil, reason:)
    end
end
