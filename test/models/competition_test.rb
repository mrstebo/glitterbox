require "test_helper"

class CompetitionTest < ActiveSupport::TestCase
  test "its phase comes from the clock" do
    competition = make_competition(:upcoming)

    assert_equal "upcoming", competition.phase
    assert_equal "entries", competition.phase(competition.entries_open_at)
    assert_equal "voting", competition.phase(competition.voting_opens_at + 1.minute)
    assert_equal "counting", competition.phase(competition.voting_closes_at)
    competition.finished_at = Time.current
    assert_equal "finished", competition.phase
  end

  test "dates have to be in order, and the theme has to be one we know" do
    competition = Competition.new(title: "Backwards", theme: "easter", entries_open_at: 1.day.from_now, voting_opens_at: Time.current, voting_closes_at: 1.hour.ago)

    assert_not competition.valid?
    assert_includes competition.errors[:voting_opens_at], "must be after entries open"
    assert_includes competition.errors[:voting_closes_at], "must be after voting opens"
    assert_includes competition.errors[:theme], "isn't one of the themes"
  end

  test "the slug comes from the title" do
    assert_equal "spooky-season", make_competition.slug
  end

  test "counting hands out places from the votes that count, and ties share a place" do
    competition = make_competition(:voting)
    entries = %w[ann bob cat dot].index_with { CompetitionEntry.create!(competition:, profile: competitor(it), snapshot: {}) }
    { "ann" => 3, "bob" => 3, "cat" => 2, "dot" => 1 }.each do |name, count|
      count.times { |n| CompetitionVote.pick!(competitor("#{name}-fan-#{n}"), entries[name], ip_address: nil) }
    end
    # A brand new account's pick doesn't count.
    CompetitionVote.pick!(competitor("newbie", joined: 1.hour.ago), entries["dot"], ip_address: nil)

    competition.count!(now: competition.voting_closes_at + 1.minute)

    assert competition.reload.finished?
    assert_equal({ "ann" => 1, "bob" => 1, "cat" => 3, "dot" => nil }, entries.transform_values { it.reload.place })
    assert_equal 1, entries["dot"].votes_counted
  end

  test "you can't count before voting closes" do
    assert_raises(ArgumentError) { make_competition(:voting).count! }
  end

  test "the job finishes competitions whose voting has closed" do
    counting, voting = make_competition(:counting, title: "Done"), make_competition(:voting, title: "Not yet")

    CompetitionJob.perform_now

    assert counting.reload.finished?
    assert_not voting.reload.finished?
  end
end
