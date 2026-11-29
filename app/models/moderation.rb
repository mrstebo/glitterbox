# Checking what people put on their profiles: pictures and text, by machine
# first and by people when the machine isn't sure (see app/models/moderation/).
module Moderation
  # The classifier gives a score from 0 to 1. Below LOOKS_FINE it's left alone,
  # at or above LOOKS_BAD it's hidden straight away (and can be appealed), and
  # anything in between waits for a person.
  Thresholds = Data.define(:looks_fine, :looks_bad) do
    def verdict(score)
      if score < looks_fine then :fine
      elsif score >= looks_bad then :bad
      else :unsure
      end
    end
  end

  # Pictures: our cartoons score about 0.08 for "nsfw", Daisy's photo 0.005.
  PICTURES = Thresholds.new(looks_fine: 0.3, looks_bad: 0.9)
  # Text: "ur an idiot lol" scores 0.97 for "toxic", and "this band is sick!!"
  # scores 0.73. That one's fine, which is why the middle goes to a person.
  TEXT = Thresholds.new(looks_fine: 0.5, looks_bad: 0.9)

  # Some kinds of text are serious enough for a lower bar. On its own,
  # "I will find you and hurt you" only scores 0.85 for "toxic", less than
  # "my brother is such an idiot lol" (0.96). But it scores 0.79 for "threat".
  SERIOUS = %w[threat severe_toxic identity_hate].freeze
  SERIOUS_TEXT = Thresholds.new(looks_fine: 0.2, looks_bad: 0.5)

  # The worst verdict across all the kinds of nastiness the model scores.
  def self.text_verdict(scores)
    verdicts = scores.map { |label, score| (SERIOUS.include?(label) ? SERIOUS_TEXT : TEXT).verdict(score) }
    %i[bad unsure].find { verdicts.include?(it) } || :fine
  end

  mattr_writer :classifier

  # Which classifier to use: the real models, a fake for tests, or none (then
  # everything waits for a person).
  def self.classifier
    @@classifier ||= case Rails.configuration.x.moderation_classifier.to_s
    when "local" then LocalModels.new(cache_dir: Rails.configuration.x.moderation_models_dir)
    when "fake" then Fake.new
    else Nobody.new
    end
  end
end
