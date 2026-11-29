require "test_helper"

class FriendRequestsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @stebo = profiles(:one)
    @tom = profiles(:two)
  end

  test "the confirm page needs you to be signed in" do
    get new_friend_request_path(username: "tom")
    assert_redirected_to new_session_path
  end

  test "the confirm page" do
    sign_in_as users(:one)
    get new_friend_request_path(username: "tom")
    assert_response :success
  end

  test "the confirm page says how you're connected, once it has loaded" do
    sign_in_as users(:one)
    gaz = User.create!(email_address: "gaz@example.com", password: "glitter123").create_profile!(username: "gaz", display_name: "Gaz")
    Friendship.create_between!(@stebo, @tom)
    Friendship.create_between!(@tom, gaz)

    get new_friend_request_path(username: "gaz"), headers: inertia_partial("friend_requests/new", "connection")

    connection = response.parsed_body.dig("props", "connection")
    assert_equal 2, connection["steps"]
    assert_equal [ "Tom" ], connection["through"].map { it["plain"] }
  end

  test "Daisy doesn't count as a connection" do
    sign_in_as users(:one)
    Friendship.create_between!(@stebo, profiles(:daisy))
    Friendship.create_between!(@tom, profiles(:daisy))

    get new_friend_request_path(username: "tom"), headers: inertia_partial("friend_requests/new", "connection")

    assert_nil response.parsed_body.dig("props", "connection")
  end

  test "sending a request" do
    sign_in_as users(:one)

    assert_difference "FriendRequest.count" do
      post friend_requests_path, params: { username: "tom" }
    end
    assert_redirected_to friends_path
  end

  test "a request without a CSRF token is refused" do
    sign_in_as users(:one)

    with_forgery_protection do
      assert_no_difference "FriendRequest.count" do
        post friend_requests_path, params: { username: "tom" }
      end
    end
    assert_response :unprocessable_content
  end

  test "you can only send so many requests an hour" do
    sign_in_as users(:one)
    strangers = (1..21).map do |n|
      User.create!(email_address: "stranger#{n}@example.com", password: "glitter123")
        .create_profile!(username: "stranger#{n}", display_name: "Stranger #{n}")
    end

    strangers.first(20).each { post friend_requests_path, params: { username: it.username } }
    assert_equal 20, @stebo.outgoing_friend_requests.count

    post friend_requests_path, params: { username: strangers.last.username }
    assert_equal 20, @stebo.outgoing_friend_requests.count
    assert_equal "That's a lot of friend requests. Try again later.", flash[:alert]
  end

  test "accepting and declining are only for the person who was asked" do
    request = FriendRequest.create!(requester: @tom, recipient: @stebo)

    sign_in_as users(:two)
    post accept_friend_request_path(request)
    assert_response :not_found

    sign_in_as users(:one)
    post accept_friend_request_path(request)
    assert @stebo.friends_with?(@tom)
  end

  test "declining" do
    request = FriendRequest.create!(requester: @tom, recipient: @stebo)
    sign_in_as users(:one)

    post decline_friend_request_path(request)

    assert_not FriendRequest.exists?(request.id)
    assert_not @stebo.friends_with?(@tom)
  end

  test "cancelling a request you sent" do
    request = FriendRequest.create!(requester: @stebo, recipient: @tom)
    sign_in_as users(:one)

    delete friend_request_path(request)

    assert_not FriendRequest.exists?(request.id)
  end

  test "profile hosts don't answer friend requests" do
    host! "stebo.glitterbox-profiles.test"
    post "/friend_requests", params: { username: "tom" }
    assert_response :not_found
  end

  private
    def with_forgery_protection
      original = ActionController::Base.allow_forgery_protection
      ActionController::Base.allow_forgery_protection = true
      yield
    ensure
      ActionController::Base.allow_forgery_protection = original
    end
end
