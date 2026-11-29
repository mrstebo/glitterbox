require "test_helper"
require "test_helpers/friend_graph_contract"

# The same questions, asked of Neo4j. These need a Neo4j to talk to: bin/box
# has one, and so does CI. Each test copies its friendships across first.
class FriendGraph::Neo4jTest < ActiveSupport::TestCase
  include FriendGraphContract

  setup { skip "set NEO4J_URL to test against Neo4j" if ENV["NEO4J_URL"].blank? }

  test "a friendship is one relationship in the graph, even though it's two rows in SQL" do
    Friendship.create_between!(@stebo, @gaz)
    copy_friendships

    assert_equal Friendship.count / 2, graph.counts["friendships"]
  end

  private
    def graph = @graph ||= FriendGraph::Neo4j.new(url: ENV["NEO4J_URL"])
    def copy_friendships = graph.rebuild!
end
