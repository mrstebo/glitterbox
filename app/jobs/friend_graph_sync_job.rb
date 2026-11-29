# Copies a change from SQL to Neo4j. It doesn't say what changed, only who:
# the job looks at SQL as it is now and makes Neo4j match. So it doesn't
# matter if it runs twice, runs late, or runs after a newer job for the same people.
class FriendGraphSyncJob < ApplicationJob
  queue_as :default

  # Neo4j may be restarting; try again a few times before giving up. The
  # nightly rebuild catches anything that slips through.
  retry_on Neo4jClient::Error, wait: :polynomially_longer, attempts: 5

  def perform(profile_id, other_id = nil)
    return unless FriendGraph.neo4j?

    graph = FriendGraph::Neo4j.new(url: FriendGraph.neo4j_url)
    other_id ? sync_friendship(graph, profile_id, other_id) : sync_profile(graph, profile_id)
  end

  private
    def sync_profile(graph, id)
      if (profile = Profile.find_by(id:))
        graph.save_profile(profile)
      else
        graph.remove_profile(id)
      end
    end

    def sync_friendship(graph, one_id, other_id)
      one, other = Profile.find_by(id: one_id), Profile.find_by(id: other_id)
      if one && other && one.friends_with?(other)
        graph.connect(one, other)
      else
        graph.disconnect(one_id, other_id)
      end
    end
end
