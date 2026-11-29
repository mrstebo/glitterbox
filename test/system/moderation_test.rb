require "application_system_test_case"

class ModerationTest < ApplicationSystemTestCase
  include ActiveJob::TestHelper

  test "a new picture is checked before it goes up" do
    sign_in_through_the_browser(users(:one))
    visit_the_editor

    attach_file "Add a picture", file_fixture("cartoon-gaz.png").to_s, make_visible: true
    assert_text "We're checking your new picture"
    assert_no_selector "img[alt='Your profile picture']"

    perform_enqueued_jobs
    # The editor asks for the picture's status every couple of seconds.
    assert_selector "img[alt='Your profile picture']", wait: 10
  end

  test "reporting a profile, a moderator hiding part of it, and the owner appealing" do
    profiles(:two).update!(about_me: "ur an idiot lol")
    users(:daisy).update!(moderator: true)

    sign_in_through_the_browser(users(:one))
    visit profile_page_url("tom")
    click_until wait_for: "Report Tom?" do
      click_link "Report this profile" if page.has_link?("Report this profile", wait: 0.5) # the link's title
    end
    choose "Bullying or harassment"
    fill_in "Anything else we should know? (optional)", with: "Name-calling"
    click_until wait_for: "You've reported this profile" do
      click_button "Send report" if page.has_button?("Send report", wait: 0.5)
    end

    click_button "Sign out"
    assert_no_button "Sign out"
    sign_in_through_the_browser(users(:daisy))
    visit moderation_root_path
    within(".moderation-case", text: "Reported profile") do
      assert_text "Name-calling"
      fill_in "Why? (the owner sees this)", with: "Calling people names isn't allowed."
    end
    click_until wait_for: "Done: hide the about me." do
      within(".moderation-case", text: "Reported profile") { click_button "Hide the About me" } if page.has_button?("Hide the About me", wait: 0.5)
    end
    assert profiles(:two).reload.hidden?(:about_me)

    click_button "Sign out"
    assert_no_button "Sign out"
    sign_in_through_the_browser(users(:two))
    visit edit_profile_path
    within(".moderation-notice") do
      assert_text "Your About me is hidden."
      assert_text "Calling people names isn't allowed."
    end
    click_button "Think we got it wrong? Ask a person to look again"
    fill_in "Tell them why (optional)", with: "It was a joke between friends"
    click_until wait_for: "You've asked a person to look again" do
      click_button "Ask for a review" if page.has_button?("Ask for a review", wait: 0.5)
    end
    assert profiles(:two).moderation_cases.sole.waiting?
  end
end
