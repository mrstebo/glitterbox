# Machine-learning models that run inside Rails, on our own servers. No
# pictures or words are sent anywhere. Two models from Hugging Face, as ONNX
# files run by the informers gem:
#
# - AdamCodd/vit-base-nsfw-detector, a vision transformer that sorts pictures
#   into "sfw" and "nsfw" (84MB, about 175ms a picture)
# - Xenova/toxic-bert, which scores text for six kinds of nastiness at once
#   (105MB, a few milliseconds a sentence)
#
# Both are downloaded the first time they're used, and loaded once per process.
class Moderation::LocalModels
  PICTURE_MODEL = "AdamCodd/vit-base-nsfw-detector"
  TEXT_MODEL = "Xenova/toxic-bert"

  def initialize(cache_dir: nil)
    Informers.cache_dir = cache_dir if cache_dir.present?
  end

  # { "nsfw" => 0.08 }
  def picture(path)
    flat = flatten(path)
    pictures.(flat.path, top_k: 2).to_h { [ it[:label], it[:score] ] }.slice("nsfw")
  ensure
    flat&.close!
  end

  # { "toxic" => 0.97, "insult" => 0.92, ... }, each from 0 to 1 on its own.
  def text(words)
    return {} if words.blank?

    self.class.words.(words.truncate(2_000), top_k: nil).to_h { [ it[:label], it[:score] ] }
  end

  def self.pictures = @pictures ||= Informers.pipeline("image-classification", PICTURE_MODEL, quantized: true)
  def self.words = @words ||= Informers.pipeline("text-classification", TEXT_MODEL)

  private
    def pictures = self.class.pictures

    # informers can't read pictures with transparency yet, and lots of
    # profile pictures have it. So put it on white and save it as plain RGB.
    def flatten(path)
      image = Vips::Image.new_from_file(path.to_s)
      image = image.flatten(background: [ 255, 255, 255 ]) if image.has_alpha?
      Tempfile.new([ "picture", ".jpg" ]).tap { image.colourspace(:srgb).write_to_file(it.path) }
    end
end
