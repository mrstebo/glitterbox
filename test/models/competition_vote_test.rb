require "test_helper"

class CompetitionVoteTest < ActiveSupport::TestCase
  setup do
    @competition = make_competition(:voting)
    @ann, @bob, @cat = competitor("ann"), competitor("bob"), competitor("cat")
    @ann_entry = CompetitionEntry.create!(competition: @competition, profile: @ann, snapshot: {})
    @bob_entry = CompetitionEntry.create!(competition: @competition, profile: @bob, snapshot: {})
  end

  test "one pick each, and you can change it" do
    CompetitionVote.pick!(@cat, @ann_entry, ip_address: nil)
    CompetitionVote.pick!(@cat, @bob_entry, ip_address: nil)

    assert_equal [ @bob_entry ], @competition.votes.map(&:entry)
  end

  test "not for your own entry" do
    error = assert_raises(ActiveRecord::RecordInvalid) { CompetitionVote.pick!(@ann, @ann_entry, ip_address: nil) }
    assert_match "your own entry", error.message
  end

  test "only while voting is open" do
    @competition.update!(entries_open_at: 1.day.ago, voting_opens_at: 1.day.from_now, voting_closes_at: 2.days.from_now)

    assert_raises(ActiveRecord::RecordInvalid) { CompetitionVote.pick!(@cat, @ann_entry, ip_address: nil) }
  end

  test "not for a disqualified entry" do
    @ann_entry.disqualify!("Copied someone else's page")

    assert_raises(ActiveRecord::RecordInvalid) { CompetitionVote.pick!(@cat, @ann_entry, ip_address: nil) }
  end

  test "picks from the owner's connection, or from accounts made for the vote, don't count" do
    CompetitionVote.pick!(competitor("ann-again", ip: @ann.user.sessions.first.ip_address), @ann_entry, ip_address: nil)
    CompetitionVote.pick!(competitor("just-joined", joined: @competition.voting_opens_at), @ann_entry, ip_address: nil)
    CompetitionVote.pick!(@cat, @ann_entry, ip_address: nil)

    reasons = CompetitionCount.new(@competition).by_entry[@ann_entry.id].to_h { [ it.vote.voter.username, it.reason ] }
    assert_equal({ "cat" => nil, "just-joined" => :new_account, "ann-again" => :owners_ip }, reasons)
  end
end
