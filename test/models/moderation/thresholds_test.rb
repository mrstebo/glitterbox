require "test_helper"

class Moderation::ThresholdsTest < ActiveSupport::TestCase
  test "scores are fine, unsure or bad" do
    assert_equal :fine, Moderation::TEXT.verdict(0.01)
    assert_equal :unsure, Moderation::TEXT.verdict(0.73), "\"this band is sick!!\" goes to a person"
    assert_equal :bad, Moderation::TEXT.verdict(0.97)
  end

  test "tests use the fake classifier" do
    assert_instance_of Moderation::Fake, Moderation.classifier
    assert_equal({ "toxic" => 0.97 }, Moderation.classifier.text("ur an idiot lol"))
  end

  test "with no classifier, every picture waits for a person" do
    assert_equal :unsure, Moderation::PICTURES.verdict(Moderation::Nobody.new.picture("anything.png")["nsfw"])
  end
end
