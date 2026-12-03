require "test_helper"

class CompetitionVotesControllerTest < ActionDispatch::IntegrationTest
  include InertiaTestHelper

  setup do
    @competition = make_competition(:entries)
    @ann, @bob, @cat = competitor("ann"), competitor("bob"), competitor("cat")
    @ann_entry, @bob_entry = CompetitionEntry.enter!(@competition, @ann), CompetitionEntry.enter!(@competition, @bob)
    @competition.update!(entries_open_at: 2.days.ago, voting_opens_at: 1.day.ago)
    sign_in_as @cat.user
  end

  test "the link on an entry only gets you to the confirm page" do
    get new_competition_vote_path(entry: @ann_entry.id), headers: inertia_partial("competition_votes/new", "entry", "picked", "instead_of")

    assert_empty @competition.votes
    assert_equal false, response.parsed_body.dig("props", "picked")
  end

  test "picking, and changing your mind" do
    post competition_votes_path, params: { entry: @ann_entry.id }
    post competition_votes_path, params: { entry: @bob_entry.id }

    assert_equal [ [ @bob_entry.id, "127.0.0.1" ] ], @competition.votes.pluck(:competition_entry_id, :ip_address)
    assert_match "Your pick is @bob's entry", flash[:notice]
  end

  test "the confirm page says when it changes your pick" do
    post competition_votes_path, params: { entry: @ann_entry.id }
    get new_competition_vote_path(entry: @bob_entry.id), headers: inertia_partial("competition_votes/new", "instead_of")

    assert_equal "ann", response.parsed_body.dig("props", "instead_of")
  end

  test "not for your own entry" do
    sign_in_as @ann.user
    post competition_votes_path, params: { entry: @ann_entry.id }

    assert_empty @competition.votes
    assert_match "your own entry", flash[:alert]
  end
end
