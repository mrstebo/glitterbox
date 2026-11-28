require "test_helper"

class FriendRequestTest < ActiveSupport::TestCase
  setup do
    @stebo = profiles(:one)
    @tom = profiles(:two)
  end

  test "sending a request" do
    assert_equal :sent, FriendRequest.send_from!(@stebo, @tom)
    assert_not @stebo.friends_with?(@tom), "not friends until it's accepted"
  end

  test "accepting makes you friends and removes the request" do
    FriendRequest.send_from!(@stebo, @tom)

    @tom.incoming_friend_requests.first.accept!

    assert @stebo.friends_with?(@tom)
    assert_empty FriendRequest.all
  end

  test "if they've already asked you, asking them back makes you friends" do
    FriendRequest.send_from!(@tom, @stebo)

    assert_equal :accepted, FriendRequest.send_from!(@stebo, @tom)
    assert @stebo.friends_with?(@tom)
  end

  test "you can't ask yourself" do
    assert_raises(ActiveRecord::RecordInvalid) { FriendRequest.send_from!(@stebo, @stebo) }
  end

  test "you can't ask the same person twice" do
    FriendRequest.send_from!(@stebo, @tom)
    assert_raises(ActiveRecord::RecordInvalid) { FriendRequest.send_from!(@stebo, @tom) }
  end

  test "you can't ask someone who's already your friend" do
    Friendship.create_between!(@stebo, @tom)
    assert_raises(ActiveRecord::RecordInvalid) { FriendRequest.send_from!(@stebo, @tom) }
  end
end
