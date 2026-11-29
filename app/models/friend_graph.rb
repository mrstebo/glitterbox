# Questions about the friendship graph: who you might know, and how you're
# connected to someone. There are two ways to answer them, with the same
# results: FriendGraph::Sql walks the friendships table, and FriendGraph::Neo4j
# asks a graph database that holds a copy of it. SQL is always the source of
# truth; Neo4j is used when NEO4J_URL is set, and if it's down we fall back to SQL.
module FriendGraph
  Suggestion = Data.define(:profile, :mutual_count, :mutual_friends)

  class << self
    def current
      neo4j? ? WithFallback.new(Neo4j.new(url: neo4j_url), Sql.new) : Sql.new
    end

    def neo4j_url = Rails.configuration.x.neo4j_url
    def neo4j? = neo4j_url.present?

    # Friends of your friends, most friends in common first.
    def suggestions(profile, limit: 5, backend: current)
      rows = backend.suggestion_rows(profile.id, exclude: excluded_from_suggestions(profile), limit:)
      people = Profile.where(id: rows.map(&:first)).index_by(&:id)
      rows.filter_map do |id, mutual_count|
        next unless (person = people[id])

        Suggestion.new(profile: person, mutual_count:, mutual_friends: mutual_friends(profile, person))
      end
    end

    # The shortest chain of friends from one profile to another, ends included,
    # or nil if there isn't one within max_depth steps.
    def path_between(from, to, max_depth: 6, backend: current)
      return [ from ] if from == to

      ids = backend.path_ids(from.id, to.id, avoid: avoided_on_paths(from, to), max_depth:)
      return unless ids

      people = Profile.where(id: ids).index_by(&:id)
      ids.map { people.fetch(it) }
    end

    # Everyone is friends with Daisy, so with her everyone is two steps from
    # everyone else, and every suggestion is "a friend of Daisy's". Leaving her
    # out shows how people are really connected.
    def first_friend_id
      Profile.where(username: Profile::FIRST_FRIEND).pick(:id)
    end

    private
      def excluded_from_suggestions(profile)
        [
          first_friend_id,
          *profile.outgoing_friend_requests.pluck(:recipient_id),
          *profile.incoming_friend_requests.pluck(:requester_id)
        ].compact
      end

      def avoided_on_paths(from, to)
        daisy = first_friend_id
        daisy && [ from.id, to.id ].exclude?(daisy) ? [ daisy ] : []
      end

      def mutual_friends(profile, other, limit: 3)
        profile.friends
          .where(id: Friendship.where(profile_id: other.id).select(:friend_id))
          .where.not(username: Profile::FIRST_FRIEND)
          .order(:username).limit(limit).to_a
      end
  end
end
