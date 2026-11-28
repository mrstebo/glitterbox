require "test_helper"

class AvatarsControllerTest < ActionDispatch::IntegrationTest
  setup { host! "stebo.glitterbox-profiles.test" }

  test "serves the resized WebP, never the original upload" do
    profiles(:daisy).avatar.attach(io: file_fixture("avatar-with-exif.jpg").open, filename: "daisy.jpg", content_type: "image/jpeg")

    get "/avatars/daisy"

    assert_response :success
    assert_equal "image/webp", response.media_type
    assert_not_includes response.body, "SECRET-HOME-ADDRESS"
    assert_match "public", response.headers["Cache-Control"]
    assert_nil response.cookies["session_id"], "profile hosts don't set cookies"
  end

  test "no picture is a 404" do
    get "/avatars/daisy"
    assert_response :not_found
  end

  test "unknown people are a 404" do
    get "/avatars/nobody"
    assert_response :not_found
  end

  test "the app host doesn't serve pictures" do
    host! "glitterbox.test"
    get "/avatars/daisy"
    assert_response :not_found
  end
end
