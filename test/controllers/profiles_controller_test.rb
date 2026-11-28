require "test_helper"

class ProfilesControllerTest < ActionDispatch::IntegrationTest
  test "editing needs you to be signed in" do
    get edit_profile_path
    assert_redirected_to new_session_path
  end

  test "edit" do
    sign_in_as users(:one)
    get edit_profile_path
    assert_response :success
  end

  test "update saves your own profile" do
    sign_in_as users(:one)

    patch profile_path, params: { display_name: "~*~StEbO~*~", about_me: "Hello", username: "hijacked" }

    assert_redirected_to edit_profile_path
    profile = profiles(:one).reload
    assert_equal "~*~StEbO~*~", profile.display_name
    assert_equal "stebo", profile.username, "the username can't be changed from here"
  end

  test "update with a blank display name is rejected" do
    sign_in_as users(:one)

    patch profile_path, params: { display_name: "" }

    assert_redirected_to edit_profile_path
    assert_equal "StEbO", profiles(:one).reload.display_name
  end
end
