require "application_system_test_case"

class UpvotesTest < ApplicationSystemTestCase
  setup do
    @tom = profiles(:two).tap { it.update_columns(show_on_home: true) }
  end

  test "upvoting from the confirm page a profile links to, and taking it back" do
    sign_in_through_the_browser(users(:one))
    visit new_upvote_path(username: "tom")
    assert_text "Upvote Tom?"
    assert_text "0 upvotes so far"

    click_button "👍 Upvote"
    assert_text "You've upvoted this page"
    assert_text "Thanks for the upvote!"
    assert_equal [ profiles(:one) ], @tom.upvotes.map(&:voter)

    click_button "Take my upvote back"
    assert_text "Upvote taken back."
    assert_empty @tom.upvotes.reload
  end

  test "upvoting from a card on the home page, without losing your place" do
    sign_in_through_the_browser(users(:one))
    visit root_path
    card = find("#profiles .profile-card", text: "@tom")
    assert_equal "false", card.find("button.card-upvote")["aria-pressed"]

    card.find("button.card-upvote").click
    assert_text "Thanks for the upvote!"

    assert_equal "true", find("#profiles .profile-card", text: "@tom").find("button.card-upvote")["aria-pressed"]
    assert_equal 1, @tom.reload.upvotes_count
  end

  test "signed out, cards show the count but there's nothing to press" do
    @tom.update_columns(upvotes_count: 3)
    visit root_path

    card = find("#profiles .profile-card", text: "@tom")
    assert_no_selector "#profiles button.card-upvote"
    assert card.has_text?("👍 3")
  end
end
