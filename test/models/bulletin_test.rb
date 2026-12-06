require "test_helper"

class BulletinTest < ActiveJob::TestCase
  setup do
    @stebo, @tom, @daisy = profiles(:one), profiles(:two), profiles(:daisy)
    Friendship.create_between!(@stebo, @tom)
  end

  test "a bulletin is held back until it's been checked, then friends see it" do
    bulletin = @tom.bulletins.create!(body: "  this band is sick!!  ")
    assert_equal "this band is sick!!", bulletin.body
    assert_empty Bulletin.for(@stebo)

    BulletinCheckJob.perform_now(bulletin.id)

    assert_equal "checking", bulletin.reload.state, "the classifier wasn't sure"
    assert_equal "bulletin", bulletin.moderation_cases.sole.subject
    assert_empty Bulletin.for(@stebo)
  end

  test "a fine one goes straight out, to friends only" do
    bulletin = @tom.bulletins.create!(body: "New song up on my profile")
    BulletinCheckJob.perform_now(bulletin.id)

    assert bulletin.reload.shown?
    assert_equal [ bulletin ], Bulletin.for(@stebo).to_a
    assert_empty Bulletin.for(@daisy), "Daisy isn't Tom's friend"
  end

  test "a nasty one is hidden" do
    bulletin = @tom.bulletins.create!(body: "ur an idiot lol")
    BulletinCheckJob.perform_now(bulletin.id)

    assert_equal "hidden", bulletin.reload.state
    assert_equal "hide_bulletin", bulletin.moderation_cases.sole.actions.sole.action
  end

  test "you always see your own, while it's checked too" do
    bulletin = @stebo.bulletins.create!(body: "Hello friends")

    assert_equal [ bulletin ], Bulletin.for(@stebo).to_a
  end

  test "old bulletins and suspended friends' bulletins aren't shown" do
    old = @tom.bulletins.create!(body: "From ages ago", state: "shown")
    old.update_columns(created_at: 15.days.ago)
    assert_empty Bulletin.for(@stebo)

    @tom.bulletins.create!(body: "Fresh", state: "shown")
    @tom.update_columns(suspended_at: Time.current)
    assert_empty Bulletin.for(@stebo)
  end

  test "five a day" do
    5.times { |n| @tom.bulletins.create!(body: "Bulletin #{n}") }

    assert_not @tom.bulletins.new(body: "One more").valid?
    travel(25.hours) { assert @tom.bulletins.new(body: "One more").valid? }
  end
end
