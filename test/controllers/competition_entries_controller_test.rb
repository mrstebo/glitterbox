require "test_helper"

class CompetitionEntriesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @competition = make_competition(:entries)
    @kit = competitor("kit")
    @kit.update!(about_me: "Spooky!!")
    TextCheckJob.perform_now(@kit.id)
    @kit.avatar.attach(io: file_fixture("avatar.png").open, filename: "avatar.png", content_type: "image/png")
    @entry = CompetitionEntry.enter!(@competition, @kit)
    host! "kit.#{ProfileHost.domain}"
  end

  test "the entry shows the snapshot, not the profile as it is now" do
    @kit.update!(about_me: "Not spooky any more")

    get "/entries/spooky-season"

    assert_response :success
    assert_match "Spooky!!", response.body
    assert_no_match "Not spooky any more", response.body
    assert_select ".glitterbox-entry", text: /@kit's entry in\s+Spooky Season/
    assert_select "img.avatar[src=?]", @entry.picture_path
  end

  test "under the same Content Security Policy as a profile" do
    get "/entries/spooky-season"

    policy = response.headers["Content-Security-Policy"]
    assert_match "default-src 'none'", policy
    assert_match "script-src 'self'", policy
    assert_match "form-action 'none'", policy
  end

  test "with its own copy of the picture" do
    @kit.avatar.purge

    get @entry.picture_path
    assert_response :success
    assert_equal "image/webp", response.media_type
  end

  test "there's a link to vote while voting's open" do
    @competition.update!(entries_open_at: 2.days.ago, voting_opens_at: 1.day.ago)

    get "/entries/spooky-season"
    assert_select "a.glitterbox-vote[href=?]", "http://glitterbox.test/competition_votes/new?entry=#{@entry.id}"
  end

  test "disqualified entries, and suspended entrants', aren't shown" do
    @entry.disqualify!("Not in the spirit of it")
    get "/entries/spooky-season"
    assert_response :not_found
  end

  test "winners get a trophy on their profile" do
    @competition.update_columns(entries_open_at: 1.month.ago, voting_opens_at: 3.weeks.ago, voting_closes_at: 2.weeks.ago, finished_at: 2.weeks.ago)
    @entry.update_columns(place: 1)

    get "/"
    assert_select ".trophies a[href='/entries/spooky-season']", text: "🏆 Spooky Season"
  end
end
