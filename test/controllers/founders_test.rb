require "test_helper"

# What founders (who entered Glitterbox's launch competition) get on their profile.
class FoundersTest < ActionDispatch::IntegrationTest
  setup do
    @launch = make_competition(:entries, theme: "launch", title: "Grand Opening")
    @kit = competitor("kit")
    @entry = CompetitionEntry.enter!(@launch, @kit)
    host! "kit.#{ProfileHost.domain}"
  end

  test "a founder gets a badge, but no shimmer until they place" do
    get "/"

    assert_select ".founder-badge", text: "🚀 Founder"
    assert_select "body:not([data-founder])"
  end

  test "the top three get a medal, and a shimmer in its colour" do
    { 1 => [ "gold", "🥇" ], 2 => [ "silver", "🥈" ], 3 => [ "bronze", "🥉" ] }.each do |place, (medal, emoji)|
      @entry.update_columns(place:)

      get "/"

      assert_select "body[data-founder=?]", medal
      assert_select ".founder-badge[data-medal=?]", medal, text: "#{emoji} Founder"
    end
  end

  test "their entry shows the badge too" do
    get "/entries/grand-opening"

    assert_select ".founder-badge", text: "🚀 Founder"
  end

  test "anyone else gets nothing" do
    competitor("lou")
    host! "lou.#{ProfileHost.domain}"

    get "/"

    assert_select ".founder-badge", count: 0
    assert_select "body:not([data-founder])"
  end

  test "the Competitions widget lists every finished competition, and how it went" do
    spooky = make_competition(:entries)
    spooky_entry = CompetitionEntry.enter!(spooky, @kit)
    [ @launch, spooky ].each { it.update_columns(entries_open_at: 1.month.ago, voting_opens_at: 3.weeks.ago, voting_closes_at: 2.weeks.ago, finished_at: 2.weeks.ago) }
    spooky_entry.update_columns(place: 2)
    @kit.update!(layout: { "template" => "single", "sections" => { "main" => %w[about_me competitions] } })

    get "/"

    assert_select ".competitions li", 2
    assert_select ".competitions li", text: /Grand Opening\s+Entered/
    assert_select ".competitions li", text: /Spooky Season\s+🥈 Second place/
    assert_select ".competitions a[href=?]", "http://kit.#{ProfileHost.domain}/entries/spooky-season"
  end

  test "the widget is something you add: it isn't on by default" do
    @launch.update_columns(entries_open_at: 1.month.ago, voting_opens_at: 3.weeks.ago, voting_closes_at: 2.weeks.ago, finished_at: 2.weeks.ago)

    get "/"

    assert_select ".competitions", count: 0
  end
end
