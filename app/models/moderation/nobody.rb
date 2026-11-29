# When there's no classifier, nothing is decided automatically: every new
# picture waits for a person, and text is left alone unless it's reported.
class Moderation::Nobody
  def picture(_path) = { "nsfw" => Moderation::PICTURES.looks_fine }
  def text(_words) = {}
end
