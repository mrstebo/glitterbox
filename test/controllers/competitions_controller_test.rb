require "test_helper"

class CompetitionsControllerTest < ActionDispatch::IntegrationTest
  include InertiaTestHelper

  setup do
    @competition = make_competition(:entries)
    @kit = competitor("kit")
  end

  def props(path, component)
    get path, headers: inertia_partial(component, *%w[running upcoming finished competition entries me moderator])
    response.parsed_body["props"]
  end

  test "anyone can see what's on" do
    running = props(competitions_path, "competitions/index")["running"]

    assert_equal [ [ "spooky-season", "entries", "Cobwebs" ] ], running.map { it.values_at("slug", "phase", "pattern") }
  end

  test "entering takes a snapshot, and you can see it" do
    sign_in_as @kit.user

    post enter_competition_path(@competition)

    assert_redirected_to competition_path(@competition)
    entry = @competition.entries.sole
    assert_equal "kit", entry.snapshot["username"]
    me = props(competition_path(@competition), "competitions/show")["me"]
    assert_equal "http://kit.glitterbox-profiles.test/entries/spooky-season", me.dig("entry", "card", "profile_url")
  end

  test "you're told why you can't enter" do
    @kit.update!(about_me: "Not checked yet")
    sign_in_as @kit.user

    post enter_competition_path(@competition)

    assert_empty @competition.entries
    assert_match "still being checked", flash[:alert]
  end

  test "you can withdraw until voting opens" do
    sign_in_as @kit.user
    post enter_competition_path(@competition)
    delete withdraw_competition_path(@competition)

    assert_empty @competition.entries
  end

  test "entries' cards link to the entry, not the profile" do
    CompetitionEntry.enter!(@competition, @kit)

    card = props(competition_path(@competition), "competitions/show")["entries"].sole["card"]
    assert_equal "http://kit.glitterbox-profiles.test/entries/spooky-season", card["profile_url"]
  end
end
