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
end
