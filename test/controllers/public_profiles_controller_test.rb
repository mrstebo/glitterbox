require "test_helper"

class PublicProfilesControllerTest < ActionDispatch::IntegrationTest
  test "anyone can see a profile" do
    get public_profile_path("stebo")

    assert_response :success
    assert_select "h1", "StEbO"
  end

  test "HTML in a profile is shown as text, not run" do
    profiles(:one).update!(about_me: "<script>alert('samy is my hero')</script>")

    get public_profile_path("stebo")

    assert_select "script", count: 0
    assert_includes response.body, "&lt;script&gt;"
  end

  test "unknown profiles are a 404" do
    get public_profile_path("nobody")
    assert_response :not_found
  end
end
