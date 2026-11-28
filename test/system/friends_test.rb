require "application_system_test_case"

class FriendsTest < ApplicationSystemTestCase
  test "asking someone to be your friend, and them saying yes" do
    sign_in_through_the_browser(users(:one))
    visit friends_path
    fill_in "Search by username", with: "to"
    within(".people", text: "@tom") { click_button "Add friend" }
    assert_text "Friend request sent to Tom."

    click_button "Sign out"
    # Signing out is an Inertia request: wait for it to finish, or it can land
    # after the next sign in and swap the session (and its CSRF token) under it.
    assert_no_button "Sign out"
    sign_in_through_the_browser(users(:two))
    visit friends_path
    assert_selector ".badge", text: "1"
    within(".people", text: "@stebo") { click_button "Accept" }
    assert_text "You and StEbO are friends now!"

    assert profiles(:one).friends_with?(profiles(:two))
  end

  test "the Add as a friend link on a profile goes to the app to confirm" do
    sign_in_through_the_browser(users(:one))

    visit profile_page_url("tom")
    click_link "+ Add Tom as a friend"

    assert_selector "h1", text: "Add Tom as a friend?"
    assert_equal "glitterbox.test", URI(current_url).host
    click_button "Send friend request"
    assert_text "Friend request sent to Tom."
  end

  test "your Top 8 shows on your profile, in your friends' colours" do
    Friendship.create_between!(profiles(:one), profiles(:daisy))
    profiles(:one).update!(
      top_friend_usernames: %w[daisy],
      layout: { "template" => "single", "sections" => { "main" => %w[top_friends] } }
    )

    visit profile_page_url("stebo")

    tile = find(".top-friend[data-friend=daisy] .tile")
    assert_match(/rgba?\(11, 58, 69/, tile.style("background-color")["background-color"])
  end
end
