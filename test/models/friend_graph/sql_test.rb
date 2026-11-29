require "test_helper"
require "test_helpers/friend_graph_contract"

class FriendGraph::SqlTest < ActiveSupport::TestCase
  include FriendGraphContract

  private
    def graph = FriendGraph::Sql.new
end
