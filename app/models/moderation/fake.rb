# A stand-in for the models in tests, so CI never downloads them. Pictures
# whose file name says "unsure" or "bad" score that way, and so do words.
class Moderation::Fake
  def picture(path)
    name = File.basename(path.to_s)
    { "nsfw" => name.include?("bad") ? 0.97 : name.include?("unsure") ? 0.5 : 0.05 }
  end

  def text(words)
    words = words.to_s.downcase
    { "toxic" => words.include?("idiot") ? 0.97 : words.include?("sick") ? 0.73 : 0.01 }
  end
end
