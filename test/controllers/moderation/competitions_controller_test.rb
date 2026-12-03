require "test_helper"

class Moderation::CompetitionsControllerTest < ActionDispatch::IntegrationTest
  include InertiaTestHelper

  setup { @moderator = users(:daisy).tap { it.update!(moderator: true) } }

  def competition_params(**overrides)
    { title: "Winter Wonderland", theme: "christmas", description: "Snow!",
      entries_open_at: "2027-12-01T09:00", voting_opens_at: "2027-12-15T09:00", voting_closes_at: "2027-12-20T09:00" }.merge(overrides)
  end

  test "it doesn't exist for people who aren't moderators" do
    sign_in_as users(:one)

    get new_moderation_competition_path
    assert_response :not_found
    post moderation_competitions_path, params: competition_params
    assert_response :not_found
    assert_empty Competition.all
  end

  test "moderators set competitions up" do
    sign_in_as @moderator

    post moderation_competitions_path, params: competition_params

    competition = Competition.sole
    assert_equal [ "winter-wonderland", "christmas", @moderator ], [ competition.slug, competition.theme, competition.created_by ]
    assert_equal Time.zone.parse("2027-12-15 09:00"), competition.voting_opens_at
  end

  test "dates out of order are sent back" do
    sign_in_as @moderator

    post moderation_competitions_path, params: competition_params(voting_closes_at: "2027-12-10T09:00")

    assert_empty Competition.all
    assert_redirected_to new_moderation_competition_path
  end

  test "disqualifying an entry after the count moves the others up" do
    competition = make_competition(:voting)
    ann, bob = competitor("ann"), competitor("bob")
    ann_entry = CompetitionEntry.create!(competition:, profile: ann, snapshot: {})
    bob_entry = CompetitionEntry.create!(competition:, profile: bob, snapshot: {})
    2.times { CompetitionVote.pick!(competitor("ann-fan-#{it}"), ann_entry, ip_address: nil) }
    CompetitionVote.pick!(competitor("bob-fan"), bob_entry, ip_address: nil)
    competition.update_columns(voting_closes_at: 1.minute.ago)
    competition.count!
    sign_in_as @moderator

    post disqualify_moderation_competition_path(competition, entry_id: ann_entry.id), params: { reason: "Copied someone's page" }

    assert_equal "Copied someone's page", ann_entry.reload.disqualified_reason
    assert_nil ann_entry.place
    assert_equal 1, bob_entry.reload.place
  end
end
