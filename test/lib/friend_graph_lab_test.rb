require "test_helper"

class FriendGraphLabTest < ActiveSupport::TestCase
  test "makes a network where everyone is also friends with Daisy" do
    made = FriendGraphLab::Network.new(120, group_size: 20, friends_in_group: 5, friends_elsewhere: 1).generate!

    assert_equal 120, FriendGraphLab.members.count
    assert_equal made[:friendships] * 2, Friendship.count
    assert_equal 120, profiles(:daisy).friends.count
  end

  test "six degrees, without Daisy" do
    FriendGraphLab::Network.new(120, group_size: 20, friends_in_group: 5, friends_elsewhere: 1).generate!

    report = FriendGraphLab::SixDegrees.new(graph: FriendGraph::Sql.new, samples: 50).run

    assert_operator report[:longest], :>, 2, "without Daisy, not everyone is 2 steps away"
    assert_equal 50, report[:steps].values.sum + report[:unconnected]
  end

  test "removes the made-up network" do
    FriendGraphLab::Network.new(30, group_size: 10).generate!
    FriendGraphLab::Network.remove!

    assert_equal 0, FriendGraphLab.members.count
    assert_equal 0, Friendship.count
  end
end
