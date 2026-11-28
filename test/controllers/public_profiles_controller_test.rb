require "test_helper"

class PublicProfilesControllerTest < ActionDispatch::IntegrationTest
  test "anyone can see a profile" do
    get public_profile_path("stebo")

    assert_response :success
    assert_select "h1", "StEbO"
  end

  test "basic formatting in a profile is rendered as HTML" do
    profiles(:one).update!(about_me: "I like <b>loud music</b>.")

    get public_profile_path("stebo")

    assert_select ".about b", text: "loud music"
  end

  test "unknown profiles are a 404" do
    get public_profile_path("nobody")
    assert_response :not_found
  end

  test "the theme is applied to the page" do
    profiles(:one).update!(theme: { accent: "#00ffff", font: "typewriter", pattern: "starfield" })

    get public_profile_path("stebo")

    assert_select "body.glitterbox-profile[data-font=typewriter][data-pattern=starfield]"
    assert_select "body[style*='--profile-accent: #00ffff']"
  end

  test "a bad theme in the database never reaches the page" do
    # Skip validation, as if something had gone wrong elsewhere.
    profiles(:one).update_column(:theme, { "accent" => "red; background: url(javascript:alert(1))" })

    get public_profile_path("stebo")

    assert_select "body[style*='--profile-accent: #ff00ff']"
    assert_not_includes response.body, "javascript:"
  end
end
