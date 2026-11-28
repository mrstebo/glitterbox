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

  test "removing a friend" do
    Friendship.create_between!(@stebo, @tom)

    delete friend_path("tom")

    assert_not @stebo.friends_with?(@tom)
    assert_not @tom.friends_with?(@stebo)
  end

  private
    def inertia_partial(component, *props)
      {
        "X-Inertia" => "true",
        "X-Inertia-Version" => InertiaRails.configuration.version.to_s,
        "X-Inertia-Partial-Component" => component,
        "X-Inertia-Partial-Data" => props.join(",")
      }
    end
end
