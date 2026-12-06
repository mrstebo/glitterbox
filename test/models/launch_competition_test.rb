require "test_helper"

class LaunchCompetitionTest < ActiveSupport::TestCase
  setup do
    @launch = make_competition(:entries, theme: "launch", title: "Grand Opening")
    @kit = competitor("kit")
  end

  test "there's only ever one launch" do
    assert @launch.launch?

    again = Competition.new(title: "Grand Opening Again", theme: "launch", entries_open_at: 1.week.from_now,
      voting_opens_at: 2.weeks.from_now, voting_closes_at: 3.weeks.from_now)
    assert_not again.valid?
    assert_includes again.errors[:theme], "is a one-off, and Glitterbox has already launched"
    assert @launch.valid?, "the launch itself can still be edited"
    assert make_competition(:upcoming, title: "Spooky Season").valid?
  end

  test "entering the launch makes you a founder, straight away" do
    assert_not @kit.founder?

    CompetitionEntry.enter!(@launch, @kit)

    assert @kit.reload.founder?
    assert_nil @kit.founder_place
  end

  test "entering any other competition doesn't" do
    CompetitionEntry.enter!(make_competition(:entries), @kit)

    assert_not @kit.reload.founder?
  end

  test "the top three get their place, once the launch is counted" do
    entry = CompetitionEntry.enter!(@launch, @kit)
    @launch.update!(entries_open_at: 3.days.ago, voting_opens_at: 2.days.ago, voting_closes_at: 1.minute.ago)
    CompetitionVote.new(competition: @launch, entry:, voter: competitor("fan"), ip_address: "198.51.100.7").save!(validate: false)

    @launch.count!

    assert_equal 1, @kit.reload.founder_place
    assert_equal({ @kit.id => 1 }, Profile.founder_places)
  end

  test "being disqualified takes the perks away" do
    CompetitionEntry.enter!(@launch, @kit).disqualify!("Not in the spirit of it")

    assert_not @kit.reload.founder?
    assert_empty Profile.founder_places
  end

  test "only founders can pick the Founder pattern" do
    @kit.theme = { pattern: "founder" }
    assert_not @kit.valid?
    assert_includes @kit.errors[:"theme.pattern"], "Founder gold is only for Glitterbox's founders"

    CompetitionEntry.enter!(@launch, @kit)
    @kit.reload.theme = { pattern: "founder" }
    assert @kit.valid?
  end

  test "and you keep it if you lose your perks" do
    entry = CompetitionEntry.enter!(@launch, @kit)
    @kit.reload.update!(theme: { pattern: "founder" })
    entry.disqualify!("Not in the spirit of it")

    @kit.reload.update!(about_me: "Still gold")
    assert_equal "founder", @kit.reload.theme.pattern
  end

  test "confetti is the launch's seasonal pattern, for everyone while it's running" do
    @kit.theme = { pattern: "confetti" }

    assert @kit.valid?
  end

  test "your competition history has every finished competition you entered, placed or not" do
    entry = CompetitionEntry.enter!(@launch, @kit)
    spooky = make_competition(:entries)
    CompetitionEntry.enter!(spooky, @kit)
    @launch.update_columns(finished_at: 1.day.ago)

    assert_equal [ entry ], @kit.competition_history.to_a, "the unfinished one isn't there yet"

    entry.disqualify!("Not in the spirit of it")
    assert_empty @kit.competition_history
  end
end
