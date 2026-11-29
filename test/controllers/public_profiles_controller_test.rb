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

  test "profiles only run the platform's own scripts, and can't be framed" do
    get "/"

    policy = response.headers["Content-Security-Policy"]
    assert_includes policy, "script-src 'self';"
    assert_not_includes policy, "unsafe-inline"
    assert_includes policy, "frame-src https://www.youtube-nocookie.com https://open.spotify.com"
    assert_includes policy, "frame-ancestors 'none'"
    assert_includes policy, "form-action 'none'"
  end

  test "widgets are placed by the layout" do
    profiles(:one).update!(
      mood: "hyper",
      interests: { "music" => "Pop punk" },
      layout: { "template" => "sidebar-left", "sections" => { "side" => %w[mood], "main" => %w[interests about_me] } }
    )

    get "/"

    assert_select ".profile[data-layout=sidebar-left]"
    assert_select "[data-section=side] .mood", text: /hyper/
    assert_select "[data-section=main] > section", count: 2
    assert_select "[data-section=main] > section:first-child.interests dd", text: "Pop punk"
  end

  test "now playing starts as a plain link, with the player URL for the widget" do
    profiles(:one).update!(now_playing_url: "https://youtu.be/dQw4w9WgXcQ")

    get "/"

    assert_select "now-playing[data-embed-url='https://www.youtube-nocookie.com/embed/dQw4w9WgXcQ'] a[href='https://www.youtube.com/watch?v=dQw4w9WgXcQ']"
    assert_select "iframe", count: 0
  end

  test "a Top 8 friend without a picture gets the first letter of their username" do
    profiles(:one).update!(display_name: "~*~xXx StEbO xXx~*~")
    Friendship.create_between!(profiles(:one), profiles(:daisy))
    profiles(:daisy).update!(top_friend_usernames: %w[stebo],
      layout: { "template" => "single", "sections" => { "main" => %w[top_friends] } })
    host! "daisy.glitterbox-profiles.test"

    get "/"

    assert_select ".top-friend[data-friend=stebo] .tile", text: "S"
  end
end
