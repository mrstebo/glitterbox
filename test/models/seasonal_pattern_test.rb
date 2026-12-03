require "test_helper"

class SeasonalPatternTest < ActiveSupport::TestCase
  setup { @kit = competitor("kit") }

  test "a seasonal pattern can't be picked when its competition isn't running" do
    @kit.theme = { pattern: "cobwebs" }

    assert_not @kit.valid?
    assert_includes @kit.errors[:"theme.pattern"], "Cobwebs is only for its competition, and it isn't running"
  end

  test "it can while it is" do
    make_competition(:entries, theme: "halloween")
    @kit.theme = { pattern: "cobwebs" }

    assert @kit.valid?
    assert_not ProfileTheme.unlocked_patterns.key?("snowfall")
  end

  test "and you keep it after the competition ends" do
    competition = make_competition(:entries, theme: "halloween")
    @kit.update!(theme: { pattern: "cobwebs" })
    competition.update!(entries_open_at: 1.month.ago, voting_opens_at: 3.weeks.ago, voting_closes_at: 2.weeks.ago)

    @kit.update!(about_me: "Still spooky")
    assert_equal "cobwebs", @kit.reload.theme.pattern
  end
end
