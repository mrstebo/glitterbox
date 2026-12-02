require "test_helper"

class UpvoteTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  setup do
    @stebo, @tom = profiles(:one), profiles(:two)
  end

  test "one upvote each" do
    Upvote.create!(voter: @stebo, profile: @tom)

    duplicate = Upvote.new(voter: @stebo, profile: @tom)
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:profile_id], "already has your upvote"
    # And if two arrive at once, the database says no to the second.
    assert_raises(ActiveRecord::RecordNotUnique) { duplicate.save!(validate: false) }
  end

  test "you can't upvote yourself" do
    vote = Upvote.new(voter: @stebo, profile: @stebo)

    assert_not vote.valid?
    assert_raises(ActiveRecord::StatementInvalid) { vote.save!(validate: false) }
  end

  test "the profile keeps count, and works out its new score" do
    assert_enqueued_with(job: RankingJob, args: [ @tom.id ]) { Upvote.create!(voter: @stebo, profile: @tom) }

    assert_equal 1, @tom.reload.upvotes_count
  end

  test "votes go when the voter does" do
    Upvote.create!(voter: @stebo, profile: @tom)
    @stebo.user.destroy!

    assert_equal 0, @tom.reload.upvotes_count
  end
end
