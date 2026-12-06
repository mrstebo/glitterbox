require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  setup do
    @stebo, @tom, @daisy = profiles(:one), profiles(:two), profiles(:daisy)
    [ @tom, @daisy ].each { it.update_columns(show_on_home: true) }
  end

  def home_props(*only)
    headers = only.any? ? inertia_partial("home/index", *only) : { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version.to_s }
    get root_path, headers: headers
    response.parsed_body["props"]
  end

  test "signed out, it shows the profiles people have chosen to share" do
    props = home_props

    assert_equal %w[daisy tom], props["random"].map { it["username"] }.sort
    assert_nil props["friends"]
    card = props["random"].find { it["username"] == "daisy" }
    assert_equal "#b37dff", card.dig("theme", "accent")
    assert_equal "starfield", card.dig("theme", "pattern")
  end

  test "recently updated doesn't repeat the newest" do
    props = home_props

    assert_empty props["newest"].map { it["username"] } & props["updated"].map { it["username"] }
  end

  test "shuffling only sends the random profiles" do
    props = home_props("random")

    assert_equal %w[random], props.keys & %w[random newest updated friends]
  end

  test "signed in, you see your friends' latest too, shared or not" do
    Friendship.create_between!(@stebo, @tom)
    @tom.update_columns(show_on_home: false)
    sign_in_as users(:one)

    props = home_props
    assert_equal %w[tom], props["friends"].map { it["username"] }
    assert_not_includes props["random"].map { it["username"] }, "tom"
  end

  test "the favourites are the profiles with the best upvote scores" do
    @tom.update_columns(upvote_score: 1.5, upvotes_count: 2)
    @daisy.update_columns(upvote_score: 3)
    @stebo.update_columns(upvote_score: 9) # Not shared on the home page.

    assert_equal %w[daisy tom], home_props["favourites"].map { it["username"] }
  end

  test "signed in, cards say whether you've upvoted them, except your own" do
    @stebo.update_columns(show_on_home: true)
    Upvote.create!(voter: @stebo, profile: @tom)
    sign_in_as users(:one)

    cards = home_props["random"].index_by { it["username"] }
    assert_equal [ true, false, nil ], cards.values_at("tom", "daisy", "stebo").map { it["voted"] }
    assert_equal 1, cards["tom"]["upvotes"]
  end

  test "signed out, cards don't ask" do
    assert_equal [ nil ], home_props["random"].map { it["voted"] }.uniq
  end

  test "founders' cards say so, with a medal for the launch's top three" do
    launch = make_competition(:entries, theme: "launch", title: "Grand Opening")
    [ @tom, @daisy ].each { TextCheckJob.perform_now(it.id) }
    CompetitionEntry.enter!(launch, @tom)
    CompetitionEntry.enter!(launch, @daisy).update_columns(place: 1)

    cards = home_props["random"].index_by { it["username"] }

    assert_equal "🚀", cards["tom"]["founder"]
    assert_equal "🥇", cards["daisy"]["founder"]
  end

  test "signed in, the Hello box has your views, and bulletins come from friends" do
    Friendship.create_between!(@stebo, @tom)
    @stebo.update_columns(views_count: 42)
    @tom.bulletins.create!(body: "Gig on Friday!", state: "shown")
    @daisy.bulletins.create!(body: "Not a friend", state: "shown")
    sign_in_as users(:one)

    props = home_props

    assert_equal 42, props.dig("me", "views")
    assert_equal [ "Gig on Friday!" ], props["bulletins"].map { it["body"] }
  end

  test "signed out, there's no Hello box, and the sign-up date is shared" do
    doors_open_at(Time.utc(2030, 3, 1))

    props = home_props

    assert_nil props["me"]
    assert_nil props["bulletins"]
    assert_equal false, props.dig("signups", "open")
  end
end
