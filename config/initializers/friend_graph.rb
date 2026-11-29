# Use Neo4j for graph questions when it's set up (see FriendGraph). The tests
# choose for themselves, so a Neo4j running in development doesn't change their answers.
Rails.application.config.x.neo4j_url = ENV["NEO4J_URL"] unless Rails.env.test?
