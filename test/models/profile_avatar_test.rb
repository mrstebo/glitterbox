require "test_helper"

class ProfileAvatarTest < ActiveSupport::TestCase
  setup { @profile = profiles(:one) }

  def attach(name, content_type)
    @profile.avatar.attach(io: file_fixture(name).open, filename: name, content_type: content_type)
  end

  test "a picture can be attached" do
    attach("avatar.png", "image/png")

    assert @profile.valid?
    assert @profile.avatar.attached?
  end

  test "what's inside the file decides its type, not the name or what the browser said" do
    attach("not-a-picture.txt", "image/png")

    assert_not @profile.valid?
    assert_includes @profile.errors[:avatar], "needs to be a JPEG, PNG or WebP picture"
  end

  test "pictures over 5MB are turned away" do
    attach("avatar.png", "image/png")
    @profile.avatar.blob.byte_size = 6.megabytes

    assert_not @profile.valid?
    assert_includes @profile.errors[:avatar], "needs to be smaller than 5MB"
  end

  test "the picture we show is a 400×400 WebP with the hidden details removed" do
    original = file_fixture("avatar-with-exif.jpg").binread
    assert_includes original, "SECRET-HOME-ADDRESS", "the test picture should start with EXIF data"

    attach("avatar-with-exif.jpg", "image/jpeg")
    @profile.save!
    shown = @profile.avatar.variant(:square).processed.download
    picture = Vips::Image.new_from_buffer(shown, "")

    assert_equal [ 400, 400 ], [ picture.width, picture.height ]
    assert_equal "webpload_buffer", picture.get("vips-loader")
    assert_not_includes shown, "SECRET-HOME-ADDRESS"
    assert_empty picture.get_fields.grep(/exif|xmp|icc/)
  end
end
