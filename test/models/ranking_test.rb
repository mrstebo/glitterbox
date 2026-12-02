require "test_helper"

class RankingTest < ActiveSupport::TestCase
  setup do
    @tom = profiles(:two)
    @tom.user.update_columns(created_at: 1.year.ago)
    @tom.user.sessions.create!(ip_address: "10.0.0.1")
    @count = 0
  end

  # Someone who's been around a while, signing in from their own place.
  def person(joined: 1.month.ago, ip: "192.0.2.#{@count += 1}")
    user = User.create!(email_address: "voter#{@count += 1}@example.com", password: "password", created_at: joined)
    user.sessions.create!(ip_address: ip)
    user.create_profile!(username: "voter-#{@count}", display_name: "Voter #{@count}")
  end

  def vote(voter, at: Time.current) = Upvote.create!(voter:, profile: @tom, created_at: at)
  def votes = Ranking.for(@tom).votes_for(@tom.id)
  def score = Ranking.for(@tom).score_for(@tom.id)

  test "a vote is worth 1, and half as much every week" do
    vote(person)
    vote(person, at: 1.week.ago)
    vote(person, at: 2.weeks.ago)

    assert_in_delta 1.75, score, 0.001
  end

  test "votes older than the window don't count at all" do
    vote(person, at: Ranking::WINDOW.ago - 1.day)

    assert_equal 0, score
  end

  test "new accounts' votes don't count yet" do
    vote(person(joined: 1.day.ago))

    assert_equal 0, score
    assert_equal :new_account, votes.first.reason
  end

  test "nor do votes from people who aren't in good standing" do
    voter = person
    vote(voter)
    voter.update_column(:suspended_at, Time.current)

    assert_equal 0, score
    assert_equal :not_in_good_standing, votes.first.reason
  end

  test "votes from where the owner signs in look like the owner, so they don't count" do
    vote(person(ip: "10.0.0.1"))

    assert_equal 0, score
    assert_equal :owners_ip, votes.first.reason
  end

  test "people who share somewhere they sign in from count once between them" do
    older, newer, elsewhere = person(ip: "198.51.100.7"), person(ip: "198.51.100.7"), person
    vote(older, at: 1.hour.ago)
    vote(newer)
    vote(elsewhere, at: 2.hours.ago)

    assert_in_delta 2, score, 0.01
    # The newest vote in the group is the one that counts.
    assert_equal({ newer => nil, older => :shared_ip, elsewhere => nil }, votes.to_h { [ it.upvote.voter, it.reason ] })
  end

  test "sharing is followed along a chain: A and B share one place, B and C another" do
    a, b, c = person(ip: "198.51.100.1"), person(ip: "198.51.100.1"), person(ip: "198.51.100.2")
    b.user.sessions.create!(ip_address: "198.51.100.2")
    [ a, b, c ].each { vote(it) }

    assert_in_delta 1, score, 0.01
  end

  test "where someone voted from counts too, as sessions go when they sign out" do
    voter = person
    voter.user.sessions.destroy_all
    Upvote.create!(voter:, profile: profiles(:daisy), ip_address: "10.0.0.1")
    vote(voter)

    assert_equal :owners_ip, votes.first.reason
  end

  test "refreshing stores everyone's score, fades the forgotten, and forgets old IP addresses" do
    vote(person)
    profiles(:daisy).update_column(:upvote_score, 3)
    old = Upvote.create!(voter: person, profile: profiles(:daisy), ip_address: "192.0.2.99", created_at: Ranking::WINDOW.ago - 1.day)

    Ranking.refresh!

    assert_in_delta 1, @tom.reload.upvote_score, 0.001
    assert_equal 0, profiles(:daisy).reload.upvote_score
    assert_nil old.reload.ip_address
  end
end
