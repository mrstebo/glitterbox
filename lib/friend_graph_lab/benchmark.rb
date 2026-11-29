# Asks SQL and Neo4j the same questions about the same people, checks they
# agree, and times them.
class FriendGraphLab::Benchmark
  Timing = Data.define(:name, :median, :p95)

  # The first thing you might write in SQL: walk outwards along friendships
  # with a recursive query until you reach them. Shown for comparison; the app
  # uses FriendGraph::Sql#path_ids instead.
  RECURSIVE_DISTANCE = <<~SQL
    WITH RECURSIVE walk(id, steps) AS (
      SELECT :from, 0
      UNION
      SELECT friendships.friend_id, walk.steps + 1
      FROM walk JOIN friendships ON friendships.profile_id = walk.id
      WHERE walk.steps < :max_depth AND friendships.friend_id <> :daisy
    )
    SELECT MIN(steps) FROM walk WHERE id = :to
  SQL

  def initialize(sql:, neo4j:, samples: 50, seed: 1)
    @backends = { "SQL" => sql, "Neo4j" => neo4j }
    @random = Random.new(seed)
    @people = FriendGraphLab.members.pluck(:id)
    raise "Make a network first: bin/rails friend_graph:generate" if @people.size < 2

    @samples = samples
    @daisy = FriendGraph.first_friend_id
  end

  def run(recursive_depths: [ 2, 3, 4 ])
    people = @people.sample(@samples, random: @random)
    pairs = Array.new(@samples) { @people.sample(2, random: @random) }

    results = []
    results += compare("People you may know", people) { |graph, id| graph.suggestion_rows(id, exclude: [ @daisy ], limit: 5) }
    results += compare("How you're connected", pairs, same: ->(path) { path&.size }) do |graph, (from, to)|
      graph.path_ids(from, to, avoid: [ @daisy ], max_depth: 6)
    end
    recursive_depths.each do |depth|
      results << time("SQL, recursive query to #{depth} steps", pairs.first(10)) { |(from, to)| recursive_distance(from, to, depth) }
    end
    results
  end

  private
    def compare(question, inputs, same: :itself.to_proc, &ask)
      answers = @backends.transform_values { |graph| inputs.map { ask.call(graph, it) } }
      mismatches = answers.values.map { it.map(&same) }.uniq.size - 1
      raise "SQL and Neo4j disagree about #{question.downcase}" if mismatches.positive?

      @backends.map { |name, graph| time("#{name}, #{question.downcase}", inputs) { ask.call(graph, it) } }
    end

    def time(name, inputs)
      inputs.first(3).each { yield it } # warm up caches first
      times = inputs.map do |input|
        started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
        yield input
        (Process.clock_gettime(Process::CLOCK_MONOTONIC) - started) * 1000
      end.sort
      Timing.new(name:, median: times[times.size / 2], p95: times[(times.size * 0.95).floor.clamp(0, times.size - 1)])
    end

    def recursive_distance(from, to, max_depth)
      sql = ActiveRecord::Base.sanitize_sql([ RECURSIVE_DISTANCE, { from:, to:, max_depth:, daisy: @daisy } ])
      ActiveRecord::Base.connection.select_value(sql)
    end
end
