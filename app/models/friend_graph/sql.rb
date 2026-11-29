# Answers graph questions from the friendships table. Each friendship is two
# rows, (profile_id, friend_id) and the other way round, so "friends of X" is
# always WHERE profile_id = X.
class FriendGraph::Sql
  # [[profile_id, mutual_count], ...] for friends of friends.
  def suggestion_rows(profile_id, exclude:, limit:)
    Friendship
      .from("friendships mine")
      .joins("JOIN friendships theirs ON theirs.profile_id = mine.friend_id")
      .joins("JOIN profiles suggested ON suggested.id = theirs.friend_id")
      .where("mine.profile_id = ?", profile_id)
      .where("theirs.friend_id <> ?", profile_id)
      .where("theirs.friend_id NOT IN (SELECT friend_id FROM friendships WHERE profile_id = ?)", profile_id)
      .where.not("mine.friend_id": exclude)
      .where.not("theirs.friend_id": exclude)
      .group("theirs.friend_id", "suggested.username")
      .order(Arel.sql("COUNT(*) DESC, suggested.username"))
      .limit(limit)
      .pluck(Arel.sql("theirs.friend_id"), Arel.sql("COUNT(*)"))
  end

  # A breadth-first search from both ends at once, one query per step. Each
  # side only ever looks at people it hasn't seen yet, so it stays quick even
  # when everyone has hundreds of friends.
  def path_ids(from_id, to_id, avoid:, max_depth:)
    # For each person we've reached: who we reached them from, and how far away they are.
    near_start = { from_id => [ nil, 0 ] }
    near_end = { to_id => [ nil, 0 ] }
    start_edge = [ from_id ]
    end_edge = [ to_id ]

    max_depth.times do
      return if start_edge.empty? || end_edge.empty?

      # Grow whichever side has fewer people on its edge.
      meetings = if start_edge.size <= end_edge.size
        start_edge = step(start_edge, near_start, avoid)
        start_edge & near_end.keys
      else
        end_edge = step(end_edge, near_end, avoid)
        end_edge & near_start.keys
      end

      if meetings.any?
        middle = meetings.min_by { near_start[it][1] + near_end[it][1] }
        return trail(near_start, middle).reverse + trail(near_end, middle).drop(1)
      end
    end

    nil
  end

  private
    def step(edge, seen, avoid)
      Friendship.where(profile_id: edge).where.not(friend_id: avoid).pluck(:profile_id, :friend_id).filter_map do |from, to|
        next if seen.key?(to)

        seen[to] = [ from, seen[from][1] + 1 ]
        to
      end
    end

    # Follows the "reached from" links back to where that side started.
    def trail(seen, id)
      ids = []
      while id
        ids << id
        id = seen[id][0]
      end
      ids
    end
end
