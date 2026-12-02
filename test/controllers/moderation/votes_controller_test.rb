require "test_helper"

class Moderation::VotesControllerTest < ActionDispatch::IntegrationTest
  include InertiaTestHelper

  setup do
    @tom = profiles(:two)
    @moderator = users(:daisy).tap { it.update!(moderator: true) }
    # Three brand new accounts, all voting for Tom from his own connection.
    @ring = 3.times.map do |n|
      user = User.create!(email_address: "fan#{n}@example.com", password: "password")
      user.create_profile!(username: "tom-fan-#{n}", display_name: "Tom fan").tap do
        Upvote.create!(voter: it, profile: @tom, ip_address: "203.0.113.66")
      end
    end
  end

  test "it doesn't exist for people who aren't moderators" do
    sign_in_as users(:one)

    get moderation_votes_path
    assert_response :not_found

    post clear_moderation_vote_path("tom")
    assert_response :not_found
    assert_equal 3, @tom.upvotes.count
  end

  test "moderators see profiles whose votes don't count, and why, but not anyone's IP address" do
    sign_in_as @moderator

    get moderation_votes_path, headers: inertia_partial("moderation/votes", "profiles")

    profile = response.parsed_body.dig("props", "profiles").sole
    assert_equal [ "tom", 3, 0 ], profile.values_at("username", "votes", "counted")
    assert_equal({ "new_account" => 3 }, profile["left_out"])
    assert_equal [ "Connection A" ], profile["voters"].map { it["connection"] }.uniq
    assert_no_match "203.0.113.66", response.body
  end

  test "votes from people who've since been suspended don't make a profile look odd" do
    @ring.each { it.user.update_columns(created_at: 1.year.ago) && it.update_columns(suspended_at: Time.current) }
    Upvote.where(voter: @ring).update_all(ip_address: nil)
    sign_in_as @moderator

    get moderation_votes_path, headers: inertia_partial("moderation/votes", "profiles")

    assert_empty response.parsed_body.dig("props", "profiles")
  end

  test "moderators can throw the votes that don't count away" do
    trusted = User.create!(email_address: "old@example.com", password: "password", created_at: 1.year.ago)
      .create_profile!(username: "old-friend", display_name: "Old friend")
    Upvote.create!(voter: trusted, profile: @tom, ip_address: "192.0.2.1")
    sign_in_as @moderator

    post clear_moderation_vote_path("tom")

    assert_equal [ trusted ], @tom.upvotes.map(&:voter)
    assert_match "Removed 3 upvotes", flash[:notice]
  end
end
