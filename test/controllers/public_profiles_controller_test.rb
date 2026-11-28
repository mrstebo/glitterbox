require "test_helper"

class PublicProfilesControllerTest < ActionDispatch::IntegrationTest
  setup { host! "stebo.glitterbox-profiles.test" }

  test "a profile is served on its own host" do
    get "/"

    assert_response :success
    assert_select "h1", "StEbO"
  end

  test "basic formatting in a profile is rendered as HTML" do
    profiles(:one).update!(about_me: "I like <b>loud music</b>.")

    get "/"

    assert_select ".about b", text: "loud music"
  end

  test "unknown profiles are a 404" do
    host! "nobody.glitterbox-profiles.test"
    get "/"
    assert_response :not_found
  end

  test "the theme is applied to the page" do
    profiles(:one).update!(theme: { accent: "#00ffff", font: "typewriter", pattern: "starfield" })

    get "/"

    assert_select "body.glitterbox-profile[data-font=typewriter][data-pattern=starfield]"
    assert_select "link[rel=stylesheet][href*='accent=%2300ffff']"
  end

  test "a bad theme in the database never reaches the page" do
    # Skip validation, as if something had gone wrong elsewhere.
    profiles(:one).update_column(:theme, { "accent" => "red; background: url(javascript:alert(1))" })

    get "/"

    assert_select "link[rel=stylesheet][href*='accent=%23ff00ff']"
    assert_not_includes response.body, "javascript:"
  end

  test "profiles run no scripts and can't be framed" do
    get "/"

    policy = response.headers["Content-Security-Policy"]
    assert_includes policy, "script-src 'none'"
    assert_includes policy, "frame-ancestors 'none'"
    assert_includes policy, "form-action 'none'"
  end
end
