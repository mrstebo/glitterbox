require "application_system_test_case"

class HomePageTest < ApplicationSystemTestCase
  setup do
    # Enough people sharing for two different random dozens.
    30.times do |n|
      User.create!(email_address: "sharer#{n}@example.com", password: "glitter123")
        .create_profile!(username: "sharer-#{n}", display_name: "Sharer #{n}", show_on_home: true)
    end
    profiles(:daisy).update_columns(show_on_home: true)
  end

  test "cards are drawn in each profile's own colours, even under the strict CSP" do
    Profile.where("username LIKE 'sharer-%'").update_all(show_on_home: false) # just Daisy
    visit root_path

    card = find("#profiles .profile-card", text: "@daisy")
    assert_equal "starfield", card["data-pattern"]
    # Daisy's background is #0b3a45. If the CSP had blocked the colours, it'd be the default purple.
    assert_match(/rgba?\(11, 58, 69/, card.style("background-color")["background-color"])
  end

  test "shuffle swaps in a different dozen, without reloading the page" do
    visit root_path
    execute_script("window.stillTheSamePage = true")
    assert_selector "#profiles .profile-card", count: 12
    before = all("#profiles .profile-card .card-link").map { it[:href] }

    click_until wait_for: "Have a look around" do
      click_button "🔀 Shuffle"
      assert_no_selector "#profiles .card-link[href='#{before.first}']", wait: 2 if before.size == 12
    end

    # The new dozen deal themselves in one by one, so wait for all twelve.
    assert_selector "#profiles .profile-card", count: 12
    after = all("#profiles .profile-card .card-link").map { it[:href] }
    assert_not_equal before.sort, after.sort
    assert evaluate_script("window.stillTheSamePage"), "a partial reload, not a new page"
  end

  test "ticking the box puts you on the home page" do
    sign_in_through_the_browser(users(:one))
    visit_the_editor
    check "Show my profile on the home page"
    click_button "Save"
    assert_text "Profile saved."

    assert profiles(:one).reload.show_on_home?
    assert_includes Profile.on_home, profiles(:one)
  end
end
