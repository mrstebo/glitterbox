require "test_helper"

# The real models are big (190MB) and slow to load, so CI doesn't run these.
# To run them: MODERATION_MODELS=1 bin/box bin/rails test test/models/moderation/local_models_test.rb
class Moderation::LocalModelsTest < ActiveSupport::TestCase
  setup do
    skip "set MODERATION_MODELS=1 to test the real models" unless ENV["MODERATION_MODELS"]
    @models = Moderation::LocalModels.new(cache_dir: ENV["MODERATION_MODELS_DIR"])
  end

  test "a cartoon and a photo of a dog are fine" do
    assert_equal :fine, Moderation::PICTURES.verdict(@models.picture(file_fixture("cartoon-gaz.png"))["nsfw"])
    assert_equal :fine, Moderation::PICTURES.verdict(@models.picture(Rails.root.join("db/seeds/avatars/daisy.jpg"))["nsfw"])
  end

  test "name-calling is bad, slang is unsure, and kind words are fine" do
    assert_equal :bad, Moderation.text_verdict(@models.text("ur an idiot lol"))
    assert_equal :unsure, Moderation.text_verdict(@models.text("this band is sick!!"))
    assert_equal :fine, Moderation.text_verdict(@models.text("Thanks 4 the add!!!"))
    assert_equal :bad, Moderation.text_verdict(@models.text("I will find you and hurt you")), "threats have a lower bar"
  end
end
