# Six degrees of separation: pick random pairs of people and count the
# friendships between them, with and without Daisy (who knows everyone).
class FriendGraphLab::SixDegrees
  def initialize(graph:, samples: 500, seed: 6)
    @graph = graph
    @samples = samples
    @random = Random.new(seed)
    @people = FriendGraphLab.members.pluck(:id)
    @daisy = FriendGraph.first_friend_id
  end

  # e.g. { steps: { 2 => 31, 3 => 402, 4 => 67 }, average: 3.07, longest: 4, unconnected: 0 }
  def run(max_depth: 12)
    lengths = Array.new(@samples) { @people.sample(2, random: @random) }.map do |from, to|
      @graph.path_ids(from, to, avoid: [ @daisy ].compact, max_depth:)&.then { it.size - 1 }
    end
    found = lengths.compact
    {
      steps: found.tally.sort.to_h,
      average: found.empty? ? nil : (found.sum.to_f / found.size).round(2),
      longest: found.max,
      unconnected: lengths.count(nil)
    }
  end
end
