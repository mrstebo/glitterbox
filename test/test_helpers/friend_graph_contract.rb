# The questions every FriendGraph backend has to answer the same way.
# Include it in a test case that defines `graph` (the backend) and,
# if the backend keeps a copy, `copy_friendships` to bring it up to date.
module FriendGraphContract
  extend ActiveSupport::Concern

  included do
    setup do
      @daisy = profiles(:daisy)
      @stebo = profiles(:one)
      # Like real people, everyone made here befriends Daisy when they join.
      @gaz, @becky, @sam, @joey, @lou, @kim = %w[gaz becky sam joey lou kim].map { join(it) }
    end

    test "suggests friends of friends, with the most friends in common first" do
      befriend @stebo, @gaz, @becky
      befriend @gaz, @sam, @joey
      befriend @becky, @sam

      assert_equal [ [ "sam", 2 ], [ "joey", 1 ] ], suggested_for(@stebo)
    end

    test "people with the same number of friends in common come in username order" do
      befriend @stebo, @gaz
      befriend @gaz, @sam, @joey, @becky

      assert_equal %w[becky joey sam], suggested_for(@stebo).map(&:first)
    end

    test "doesn't suggest you, your friends, or people with a request waiting" do
      befriend @stebo, @gaz, @becky
      befriend @gaz, @becky, @sam, @joey, @lou
      FriendRequest.create!(requester: @stebo, recipient: @sam)
      FriendRequest.create!(requester: @joey, recipient: @stebo)

      assert_equal [ "lou" ], suggested_for(@stebo).map(&:first)
    end

    test "being friends with Daisy doesn't make everyone a suggestion" do
      befriend @stebo, @gaz

      assert_empty suggested_for(@stebo), "everyone else is only a friend of Daisy's"
    end

    test "lists a few of the friends you have in common, not Daisy" do
      befriend @stebo, @gaz, @becky
      befriend @sam, @gaz, @becky

      suggestion = FriendGraph.suggestions(@stebo, backend: graph_with_copy).first
      assert_equal %w[becky gaz], suggestion.mutual_friends.map(&:username)
    end

    test "finds the shortest chain of friends" do
      befriend @stebo, @gaz, @becky
      befriend @gaz, @sam
      befriend @sam, @joey
      befriend @becky, @lou
      befriend @lou, @kim
      befriend @kim, @joey

      assert_equal %w[stebo gaz sam joey], path(@stebo, @joey)
      assert_equal %w[joey sam gaz stebo], path(@joey, @stebo)
    end

    test "the chain doesn't go through Daisy" do
      befriend @stebo, @gaz
      befriend @gaz, @sam
      befriend @sam, @joey

      assert_equal %w[stebo gaz sam joey], path(@stebo, @joey), "not stebo → daisy → joey"
    end

    test "nobody is connected if Daisy is all they have in common" do
      befriend @stebo, @gaz

      assert_nil path(@stebo, @sam)
    end

    test "you can still find the way to Daisy herself" do
      assert_equal %w[gaz daisy], path(@gaz, @daisy)
    end

    test "gives up after max_depth steps" do
      befriend @stebo, @gaz
      befriend @gaz, @sam
      befriend @sam, @joey

      assert_nil path(@stebo, @joey, max_depth: 2)
      assert_equal 4, path(@stebo, @joey, max_depth: 3).size
    end

    test "a path to yourself is just you" do
      assert_equal %w[stebo], path(@stebo, @stebo)
    end
  end

  private
    def join(username)
      User.create!(email_address: "#{username}@example.com", password: "glitter123")
        .create_profile!(username:, display_name: username.capitalize)
    end

    def befriend(profile, *others)
      others.each { Friendship.create_between!(profile, it) }
    end

    def graph_with_copy
      copy_friendships if respond_to?(:copy_friendships, true)
      graph
    end

    def suggested_for(profile)
      FriendGraph.suggestions(profile, backend: graph_with_copy).map { [ it.profile.username, it.mutual_count ] }
    end

    def path(from, to, max_depth: 6)
      FriendGraph.path_between(from, to, max_depth:, backend: graph_with_copy)&.map(&:username)
    end
end
