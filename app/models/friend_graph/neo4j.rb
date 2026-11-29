# Answers graph questions with Neo4j. It holds a copy of the friendships:
# a (:Profile {id, username}) node for each profile, and one FRIEND
# relationship for each friendship (SQL needs two rows; a graph doesn't care
# which way a relationship points, so one will do).
class FriendGraph::Neo4j
  # The label on profile nodes. The tests give each worker its own, so they
  # can share one Neo4j without seeing each other's profiles.
  mattr_accessor :label, default: "Profile"

  def initialize(url:)
    @neo4j = Neo4jClient.new(url)
    raise ArgumentError, "bad label #{label.inspect}" unless label.match?(/\A[A-Za-z][A-Za-z0-9_]*\z/)
  end

  def suggestion_rows(profile_id, exclude:, limit:)
    query(<<~CYPHER, me: profile_id, exclude:, limit:).map { [ it["id"], it["mutual"] ] }
      MATCH (me:#{label} {id: $me})-[:FRIEND]-(friend)-[:FRIEND]-(suggested)
      WHERE suggested <> me
        AND NOT (me)-[:FRIEND]-(suggested)
        AND NOT friend.id IN $exclude
        AND NOT suggested.id IN $exclude
      RETURN suggested.id AS id, suggested.username AS username, count(DISTINCT friend) AS mutual
      ORDER BY mutual DESC, username
      LIMIT $limit
    CYPHER
  end

  def path_ids(from_id, to_id, avoid:, max_depth:)
    # A path's length can't be a parameter in Cypher, so it goes in the query (it's always an integer).
    query(<<~CYPHER, from: from_id, to: to_id, avoid:).first&.fetch("ids")
      MATCH (from:#{label} {id: $from}), (to:#{label} {id: $to})
      MATCH path = shortestPath((from)-[:FRIEND*..#{Integer(max_depth)}]-(to))
      WHERE none(person IN nodes(path) WHERE person.id IN $avoid)
      RETURN [person IN nodes(path) | person.id] AS ids
    CYPHER
  end

  # Keeping the copy in step with SQL. Each of these is safe to run twice.
  def save_profile(profile)
    query("MERGE (p:#{label} {id: $id}) SET p.username = $username", id: profile.id, username: profile.username)
  end

  def remove_profile(id)
    query("MATCH (p:#{label} {id: $id}) DETACH DELETE p", id:)
  end

  def connect(one, other)
    query(<<~CYPHER, one: one.id, one_username: one.username, other: other.id, other_username: other.username)
      MERGE (a:#{label} {id: $one}) SET a.username = $one_username
      MERGE (b:#{label} {id: $other}) SET b.username = $other_username
      MERGE (a)-[:FRIEND]-(b)
    CYPHER
  end

  def disconnect(one_id, other_id)
    query("MATCH (:#{label} {id: $one})-[f:FRIEND]-(:#{label} {id: $other}) DELETE f", one: one_id, other: other_id)
  end

  # Throws the copy away and makes it again from SQL. It uses MERGE, not
  # CREATE, because sync jobs can be adding the same people while it runs.
  def rebuild!(batch_size: 5_000)
    query("CREATE CONSTRAINT #{label.underscore}_id IF NOT EXISTS FOR (p:#{label}) REQUIRE p.id IS UNIQUE")
    query("MATCH (p:#{label}) CALL (p) { DETACH DELETE p } IN TRANSACTIONS OF 10000 ROWS")

    Profile.in_batches(of: batch_size) do |profiles|
      query("UNWIND $rows AS row MERGE (p:#{label} {id: row.id}) SET p.username = row.username",
        rows: profiles.pluck(:id, :username).map { |id, username| { id:, username: } })
    end

    # Each friendship once: only the row where profile_id is the smaller id.
    Friendship.where("profile_id < friend_id").in_batches(of: batch_size) do |friendships|
      query(<<~CYPHER, rows: friendships.pluck(:profile_id, :friend_id))
        UNWIND $rows AS row
        MATCH (a:#{label} {id: row[0]}), (b:#{label} {id: row[1]})
        MERGE (a)-[:FRIEND]-(b)
      CYPHER
    end
  end

  def counts
    query("MATCH (p:#{label}) OPTIONAL MATCH (p)-[f:FRIEND]->() RETURN count(DISTINCT p) AS profiles, count(f) AS friendships").first
  end

  private
    def query(...) = @neo4j.query(...)
end
