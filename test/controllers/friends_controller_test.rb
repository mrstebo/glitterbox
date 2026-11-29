require "test_helper"

class FriendsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @stebo = profiles(:one)
    @tom = profiles(:two)
    sign_in_as users(:one)
  end

  test "the friends page" do
    get friends_path
    assert_response :success
  end

  test "search results only come with a partial reload" do
    get friends_path, params: { q: "to" }
    assert_not_includes response.body, "search_results"

    get friends_path, params: { q: "to" }, headers: inertia_partial("friends/index", "search_results")
    results = response.parsed_body.dig("props", "search_results")
    assert_equal [ "tom" ], results.map { it["username"] }
    assert_equal "none", results.first["status"]
  end

  test "people you may know come after the page has loaded" do
    gaz = User.create!(email_address: "gaz@example.com", password: "glitter123").create_profile!(username: "gaz", display_name: "Gaz")
    Friendship.create_between!(@stebo, @tom)
    Friendship.create_between!(@tom, gaz)

    get friends_path
    assert_not_includes response.body, "mutual_count"

    get friends_path, headers: inertia_partial("friends/index", "suggestions")
    suggestion = response.parsed_body.dig("props", "suggestions").sole
    assert_equal [ "gaz", 1, [ "Tom" ] ], suggestion.values_at("username", "mutual_count", "mutual_friends")
  end

  test "removing a friend" do
    Friendship.create_between!(@stebo, @tom)

    delete friend_path("tom")

    assert_not @stebo.friends_with?(@tom)
    assert_not @tom.friends_with?(@stebo)
  end
end
