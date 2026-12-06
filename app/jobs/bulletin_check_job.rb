# Checks a new bulletin before anyone else sees it, with the same classifier
# and thresholds as profile text (see TextCheckJob). Unlike a profile, a
# bulletin is held back until then: it goes out to all your friends at once.
class BulletinCheckJob < ApplicationJob
  queue_as :default

  def perform(bulletin_id)
    bulletin = Bulletin.find_by(id: bulletin_id) or return
    return unless bulletin.state == "checking"

    scores = Moderation.classifier.text(bulletin.body)
    bulletin.update!(scores:)

    case Moderation.text_verdict(scores)
    when :fine
      bulletin.show!
    when :unsure
      bulletin.moderation_cases.create!(profile: bulletin.profile, subject: "bulletin", source: "classifier", snapshot: bulletin.body, scores:)
    when :bad
      kase = bulletin.moderation_cases.create!(profile: bulletin.profile, subject: "bulletin", source: "classifier", snapshot: bulletin.body, scores:)
      kase.decide!("hide_bulletin", moderator: nil, reason: TextCheckJob::LOOKS_ABUSIVE)
    end
  end
end
