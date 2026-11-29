require "test_helper"

class FriendGraph::WithFallbackTest < ActiveSupport::TestCase
  test "asks SQL when Neo4j can't be reached" do
    stebo, daisy = profiles(:one), profiles(:daisy)
    Friendship.create_between!(stebo, daisy)
    nowhere = FriendGraph::Neo4j.new(url: "http://neo4j:password@127.0.0.1:9")
    graph = FriendGraph::WithFallback.new(nowhere, FriendGraph::Sql.new)

    assert_equal [ stebo, daisy ], FriendGraph.path_between(stebo, daisy, backend: graph)
  end
end
