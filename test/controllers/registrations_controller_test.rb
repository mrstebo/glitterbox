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

  test "before the doors open, you can't sign up" do
    doors_open_at(1.month.from_now)

    get new_registration_path
    assert_redirected_to root_path

    assert_no_difference "User.count" do
      post registration_path, params: { username: "gaz", email_address: "gaz@example.com", password: "glitter123" }
    end
    assert_redirected_to root_path
  end

  test "signing up takes you off the waitlist, and you can have the name you held" do
    doors_open_at(1.day.ago)
    WaitlistEntry.create!(email: "gaz@example.com", username: "gaz", confirmed_at: 1.week.ago)

    post registration_path, params: { username: "gaz", email_address: "gaz@example.com", password: "glitter123" }

    assert_redirected_to edit_profile_path
    assert_equal 0, WaitlistEntry.count
  end
end
