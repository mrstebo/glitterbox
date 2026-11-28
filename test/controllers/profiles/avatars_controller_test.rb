require "test_helper"

class Profiles::AvatarsControllerTest < ActionDispatch::IntegrationTest
  test "uploading needs you to be signed in" do
    post profile_avatar_path, params: { avatar: fixture_file_upload("avatar.png", "image/png") }

    assert_redirected_to new_session_path
    assert_not profiles(:one).avatar.attached?
  end

  test "uploading a picture" do
    sign_in_as users(:one)

    post profile_avatar_path, params: { avatar: fixture_file_upload("avatar.png", "image/png") }

    assert_redirected_to edit_profile_path
    assert profiles(:one).reload.avatar.attached?
  end

  test "something that isn't a picture is turned away" do
    sign_in_as users(:one)

    post profile_avatar_path, params: { avatar: fixture_file_upload("not-a-picture.txt", "image/png") }

    assert_redirected_to edit_profile_path
    assert_not profiles(:one).reload.avatar.attached?
    assert_equal [ "needs to be a JPEG, PNG or WebP picture" ], session[:inertia_errors][:avatar]
  end

  test "removing your picture" do
    sign_in_as users(:one)
    profiles(:one).avatar.attach(io: file_fixture("avatar.png").open, filename: "avatar.png", content_type: "image/png")

    delete profile_avatar_path

    assert_redirected_to edit_profile_path
    assert_not profiles(:one).reload.avatar.attached?
  end
end
