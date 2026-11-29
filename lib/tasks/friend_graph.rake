namespace :friend_graph do
  desc "Copy every profile and friendship from SQL to Neo4j, from scratch"
  task rebuild: :environment do
    abort "Set NEO4J_URL first" unless FriendGraph.neo4j?
    graph = FriendGraph::Neo4j.new(url: FriendGraph.neo4j_url)
    graph.rebuild!
    puts "Neo4j has #{graph.counts.map { |what, count| "#{count} #{what}" }.join(" and ")}."
  end

  desc "Make a big made-up network to try the graph on (development only): friend_graph:generate[10000]"
  task :generate, [ :size ] => :environment do |_, args|
    abort "This replaces data, so it only runs in development" unless Rails.env.development?
    made = FriendGraphLab::Network.new(Integer(args[:size] || 10_000)).generate!
    puts "Made #{made[:people]} people with #{made[:friendships]} friendships. Now run friend_graph:rebuild."
  end

  desc "Remove the made-up network"
  task remove_generated: :environment do
    abort "Development only" unless Rails.env.development?
    FriendGraphLab::Network.remove!
  end

  desc "Time SQL and Neo4j answering the same questions"
  task benchmark: :environment do
    abort "Set NEO4J_URL first" unless FriendGraph.neo4j?
    results = FriendGraphLab::Benchmark.new(sql: FriendGraph::Sql.new, neo4j: FriendGraph::Neo4j.new(url: FriendGraph.neo4j_url)).run
    puts "#{FriendGraphLab.members.count} people, #{Friendship.count / 2} friendships. SQL and Neo4j agreed on every answer."
    width = results.map { it.name.size }.max
    results.each { puts "#{it.name.ljust(width)}  median #{format("%8.2f", it.median)}ms   p95 #{format("%8.2f", it.p95)}ms" }
  end

  desc "Six degrees of separation, leaving Daisy out"
  task degrees: :environment do
    graph = FriendGraph.neo4j? ? FriendGraph::Neo4j.new(url: FriendGraph.neo4j_url) : FriendGraph::Sql.new
    report = FriendGraphLab::SixDegrees.new(graph:).run
    puts "With Daisy, everyone is at most 2 steps from everyone else. Without her:"
    report[:steps].each { |steps, count| puts "  #{steps} steps: #{count} pairs" }
    puts "  Average #{report[:average]}, longest #{report[:longest]}, not connected at all: #{report[:unconnected]}"
  end
end
