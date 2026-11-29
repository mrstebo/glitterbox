require "application_system_test_case"

class FriendsTest < ApplicationSystemTestCase
  test "asking someone to be your friend, and them saying yes" do
    sign_in_through_the_browser(users(:one))
    visit friends_path
    fill_in "Search by username", with: "to"
    assert_selector ".people", text: "@tom"
    click_until wait_for: "Friend request sent to Tom." do
      within(".people", text: "@tom") { click_button "Add friend" } if page.has_button?("Add friend", wait: 0.5)
    end

    click_button "Sign out"
    # Signing out is an Inertia request: wait for it to finish, or it can land
    # after the next sign in and swap the session (and its CSRF token) under it.
    assert_no_button "Sign out"
    sign_in_through_the_browser(users(:two))
    visit friends_path
    assert_selector ".badge", text: "1"
    click_until wait_for: "You and StEbO are friends now!" do
      within(".people", text: "@stebo") { click_button "Accept" } if page.has_button?("Accept", wait: 0.5)
    end
    assert_text "Your friends (1)"

    assert profiles(:one).friends_with?(profiles(:two))
  end

  test "the Add as a friend link on a profile goes to the app to confirm" do
    sign_in_through_the_browser(users(:one))

    visit profile_page_url("tom")
    # Cross-host link (profile host → app). On CI Chrome sometimes swallows the
    # click and never navigates, so retry until the confirm page is there.
    click_until wait_for: "Add Tom as a friend?" do
      click_link "+ Add Tom as a friend" if page.has_link?("+ Add Tom as a friend", wait: 0.5)
    end
    assert_equal "glitterbox.test", URI(current_url).host
    click_until wait_for: "Friend request sent to Tom." do
      click_button "Send friend request" if page.has_button?("Send friend request", wait: 0.5)
    end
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

  test "people you may know, and how you know them" do
    gaz = User.create!(email_address: "gaz@example.com", password: "glitter123").create_profile!(username: "gaz", display_name: "Gaz")
    Friendship.create_between!(profiles(:one), profiles(:two))
    Friendship.create_between!(profiles(:two), gaz)
    sign_in_through_the_browser(users(:one))

    visit new_friend_request_path(username: "gaz")
    assert_selector ".connection", text: "You → Tom → Gaz"

    visit friends_path
    assert_selector ".people", text: "1 friend in common: Tom"
    click_until wait_for: "Friend request sent to Gaz." do
      within(".people li", text: "@gaz") { click_button "Add friend" } if page.has_button?("Add friend", wait: 0.5)
    end
  end
end
