# Makes Neo4j's copy again from scratch, every night, in case a sync job was
# lost. SQL is the source of truth, so this is always safe.
class FriendGraphRebuildJob < ApplicationJob
  queue_as :default

  def perform
    FriendGraph::Neo4j.new(url: FriendGraph.neo4j_url).rebuild! if FriendGraph.neo4j?
  end
end
