# A stand-in for the models in tests, so CI never downloads them. Every
# picture gets the same score (0.05 unless a test says otherwise), and text
# scores by a few made-up words.
class Moderation::Fake
  def initialize(picture_score: 0.05)
    @picture_score = picture_score
  end

  def picture(_path) = { "nsfw" => @picture_score }

  def text(words)
    words = words.to_s.downcase
    return { "toxic" => 0.84, "threat" => 0.79 } if words.include?("hurt you")

    { "toxic" => words.include?("idiot") ? 0.97 : words.include?("sick") ? 0.73 : 0.01 }
  end
end
