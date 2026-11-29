require "test_helper"

class Moderation::PictureHashTest < ActiveSupport::TestCase
  test "a smaller, worse copy of a picture has nearly the same fingerprint" do
    original = Moderation::PictureHash.fingerprint(file_fixture("cartoon-gaz.png"))

    Tempfile.create([ "copy", ".jpg" ]) do |copy|
      Vips::Image.new_from_file(file_fixture("cartoon-gaz.png").to_s).flatten(background: [ 255, 255, 255 ])
        .resize(0.37).write_to_file(copy.path, Q: 40)

      assert Moderation::PictureHash.same_picture?(original, Moderation::PictureHash.fingerprint(copy.path))
    end
  end

  test "a different picture doesn't match" do
    gaz = Moderation::PictureHash.fingerprint(file_fixture("cartoon-gaz.png"))
    becky = Moderation::PictureHash.fingerprint(file_fixture("cartoon-becky.png"))

    assert_not Moderation::PictureHash.same_picture?(gaz, becky)
  end

  test "the block list finds a picture by its fingerprint" do
    BlockedPicture.create!(fingerprint: Moderation::PictureHash.fingerprint(file_fixture("cartoon-gaz.png")), note: "a stand-in for the demo")

    assert BlockedPicture.matching(Moderation::PictureHash.fingerprint(file_fixture("cartoon-gaz.png")))
    assert_nil BlockedPicture.matching(Moderation::PictureHash.fingerprint(file_fixture("cartoon-becky.png")))
  end
end
