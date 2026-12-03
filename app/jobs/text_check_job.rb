# Checks what someone has written after they save it. Text isn't held back
# like pictures (that would make editing miserable): it's hidden straight
# away if the classifier is sure, and sent to a person if it isn't.
class TextCheckJob < ApplicationJob
  queue_as :default

  LOOKS_ABUSIVE = "This looks like it might be bullying, threats or abuse, which aren't allowed on Glitterbox."

  def perform(profile_id)
    profile = Profile.find_by(id: profile_id) or return

    self.class.texts(profile).each do |part, text|
      digest = Digest::SHA256.hexdigest(text)
      next if profile.checked_digests[part] == digest # unchanged since we last looked

      check(profile, part, text)
      profile.update_column(:checked_digests, profile.checked_digests.merge(part => digest))
    end
  end

  # The words people will actually see: no HTML, no display name codes.
  def self.texts(profile)
    {
      "about_me" => Nokogiri::HTML5.fragment(AboutMeSanitizer.call(profile.about_me)).text.squish,
      "display_name" => DisplayName.new(profile.display_name).plain,
      "interests" => profile.interests.values.compact_blank.join(". ")
    }
  end

  # Has everything they've written been checked, as it's saved now? (Read from
  # the database: the job updates its own copy of the profile, not yours.)
  def self.checked?(profile)
    saved = Profile.find(profile.id)
    texts(saved).all? { |part, text| saved.checked_digests[part] == Digest::SHA256.hexdigest(text) }
  end

  private

    def check(profile, part, text)
      scores = Moderation.classifier.text(text)
      open_case = profile.moderation_cases.waiting.find_by(subject: part, source: "classifier")

      case Moderation.text_verdict(scores)
      when :fine
        open_case&.decide!("dismiss", moderator: nil, reason: "Changed to something that looks fine")
        # If the machine hid the old words, and the new ones look fine, show them.
        last = profile.moderation_cases.closed.where(subject: part).order(:closed_at).last
        profile.show!(part) if profile.hidden?(part) && last && !last.decided_by_a_person?
      when :unsure
        attributes = { snapshot: text, scores: }
        open_case ? open_case.update!(attributes) : profile.moderation_cases.create!(subject: part, source: "classifier", **attributes)
      when :bad
        kase = open_case || profile.moderation_cases.create!(subject: part, source: "classifier", snapshot: text, scores:)
        kase.update!(snapshot: text, scores:)
        kase.decide!("hide_#{part}", moderator: nil, reason: LOOKS_ABUSIVE)
      end
    end
end
