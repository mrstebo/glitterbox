require "test_helper"

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  test "new" do
    get new_registration_path
    assert_response :success
  end

  test "signing up creates a user and their profile, and signs them in" do
    assert_difference [ "User.count", "Profile.count" ] do
      post registration_path, params: { username: "Gaz", email_address: "gaz@example.com", password: "glitter123" }
    end

    assert_redirected_to edit_profile_path
    assert cookies[:session_id]
    profile = User.find_by!(email_address: "gaz@example.com").profile
    assert_equal "gaz", profile.username
    assert profile.friends_with?(profiles(:daisy)), "everyone's first friend is Daisy"
  end

  test "an invalid username sends you back to the form" do
    assert_no_difference "User.count" do
      post registration_path, params: { username: "no spaces", email_address: "gaz@example.com", password: "glitter123" }
    end

    assert_redirected_to new_registration_path
    assert_nil cookies[:session_id]
  end
end
