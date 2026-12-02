require "test_helper"

class UpvotesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @stebo, @tom = profiles(:one), profiles(:two)
    sign_in_as users(:one)
  end

  def inertia_get(path)
    get path, headers: { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version.to_s }
    response.parsed_body["props"]
  end

  test "upvoting needs you to be signed in" do
    sign_out
    get new_upvote_path(username: "tom")
    assert_redirected_to new_session_path
  end

  test "the link on a profile only gets you to the confirm page" do
    assert_no_difference("Upvote.count") { inertia_get(new_upvote_path(username: "tom")) }

    props = inertia_get(new_upvote_path(username: "tom"))
    assert_equal "tom", props.dig("profile", "username")
    assert_equal false, props["voted"]
    assert_equal false, props["yourself"]
  end

  test "pressing the button upvotes, and remembers where from" do
    assert_difference("Upvote.count") { post upvotes_path, params: { username: "tom" } }

    vote = @tom.upvotes.sole
    assert_equal @stebo, vote.voter
    assert_equal "127.0.0.1", vote.ip_address
    assert_redirected_to new_upvote_path(username: "tom")
    assert_match "Thanks for the upvote", flash[:notice]
  end

  test "upvoting twice keeps one" do
    post upvotes_path, params: { username: "tom" }
    assert_no_difference("Upvote.count") { post upvotes_path, params: { username: "tom" } }
    assert_equal "Profile already has your upvote", flash[:alert]
  end

  test "you can't upvote yourself" do
    assert_no_difference("Upvote.count") { post upvotes_path, params: { username: "stebo" } }
    assert_equal true, inertia_get(new_upvote_path(username: "stebo"))["yourself"]
  end

  test "taking an upvote back" do
    post upvotes_path, params: { username: "tom" }
    delete upvote_path("tom")

    assert_empty @tom.upvotes
    assert_equal 0, @tom.reload.upvotes_count
  end

  test "after 30 upvotes in an hour, you have a break" do
    others = 31.times.map do |n|
      User.create!(email_address: "rate#{n}@example.com", password: "password").create_profile!(username: "rate-#{n}", display_name: "Rate #{n}")
    end

    others.first(30).each { post upvotes_path, params: { username: it.username } }
    assert_no_difference("Upvote.count") { post upvotes_path, params: { username: others.last.username } }
    assert_match "That's a lot of upvotes", flash[:alert]
  end
end
