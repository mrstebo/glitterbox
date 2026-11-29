require "test_helper"

class FriendGraphSyncJobTest < ActiveJob::TestCase
  setup do
    @stebo, @tom = profiles(:one), profiles(:two)
  end

  test "making or ending a friendship asks for a sync once it's committed" do
    assert_enqueued_with(job: FriendGraphSyncJob, args: [ @stebo.id, @tom.id ]) { Friendship.create_between!(@stebo, @tom) }
    assert_enqueued_with(job: FriendGraphSyncJob, args: [ @tom.id, @stebo.id ]) { Friendship.end_between!(@tom, @stebo) }
  end

  test "nothing is sent if the friendship is rolled back" do
    assert_no_enqueued_jobs only: FriendGraphSyncJob do
      Friendship.transaction do
        Friendship.create_between!(@stebo, @tom)
        raise ActiveRecord::Rollback
      end
    end
  end

  test "does nothing without Neo4j" do
    assert_nothing_raised { FriendGraphSyncJob.perform_now(@stebo.id, @tom.id) }
  end

  class WithNeo4jTest < ActiveJob::TestCase
    setup do
      skip "set NEO4J_URL to test against Neo4j" if ENV["NEO4J_URL"].blank?
      Rails.configuration.x.neo4j_url = ENV["NEO4J_URL"]
      @graph = FriendGraph::Neo4j.new(url: ENV["NEO4J_URL"])
      @graph.rebuild!
      @stebo, @tom = profiles(:one), profiles(:two)
    end

    teardown { Rails.configuration.x.neo4j_url = nil }

    test "copies what SQL says now, however many times it runs" do
      Friendship.create_between!(@stebo, @tom)
      2.times { FriendGraphSyncJob.perform_now(@stebo.id, @tom.id) }
      assert_equal 1, @graph.counts["friendships"]

      Friendship.end_between!(@stebo, @tom)
      2.times { FriendGraphSyncJob.perform_now(@tom.id, @stebo.id) }
      assert_equal 0, @graph.counts["friendships"]
    end

    test "a late job for an old friendship doesn't bring it back" do
      Friendship.create_between!(@stebo, @tom)
      Friendship.end_between!(@stebo, @tom)

      FriendGraphSyncJob.perform_now(@stebo.id, @tom.id) # the job from creating it, running last

      assert_equal 0, @graph.counts["friendships"]
    end

    test "renaming and removing profiles" do
      @stebo.update!(username: "stebo2")
      FriendGraphSyncJob.perform_now(@stebo.id)
      assert_equal [ [ @stebo.id ] ], @graph.send(:query, "MATCH (p:#{FriendGraph::Neo4j.label} {username: 'stebo2'}) RETURN p.id AS id").map(&:values)

      @stebo.user.destroy!
      FriendGraphSyncJob.perform_now(@stebo.id)
      assert_equal 2, @graph.counts["profiles"]
    end
  end
end
