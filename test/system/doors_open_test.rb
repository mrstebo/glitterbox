require "application_system_test_case"

class DoorsOpenTest < ApplicationSystemTestCase
  include ActiveJob::TestHelper
  include ActionMailer::TestHelper

  test "before the doors open, you join the waitlist, confirm, and your name is held" do
    doors_open_at(1.month.from_now)
    visit root_path
    assert_text "Join the waitlist"
    assert_no_link "Sign up"

    fill_in "Username", with: "wendy"
    fill_in "Email address", with: "wendy@example.com"
    check "consent", allow_label_click: true
    click_until(wait_for: "Check your email!") { click_button "⏳ Hold my name" }

    perform_enqueued_jobs
    mail = ActionMailer::Base.deliveries.last
    assert_equal [ "wendy@example.com" ], mail.to
    confirm = mail.text_part.body.to_s[%r{http://\S+/waitlist/confirm/\S+}]

    visit URI(confirm).request_uri
    assert_text "@wendy is yours"
    assert WaitlistEntry.holding?("wendy")
  end

  test "signed in, you get a Hello box, and can post a bulletin" do
    profiles(:one).update_columns(views_count: 42)
    sign_in_through_the_browser(users(:one))
    visit root_path

    assert_text "Hello, stebo!"
    assert_text "Your profile has been viewed 42 times."

    fill_in "Your bulletin", with: "Gig on Friday!"
    click_until(wait_for: "Bulletin posted!") { click_button "📢 Post it" }
    assert_text "Gig on Friday!"
  end

  test "a moderator posts an announcement, and it's on the home page" do
    users(:daisy).update!(moderator: true)
    sign_in_through_the_browser(users(:daisy))
    visit new_moderation_announcement_path

    fill_in "Title", with: "The Grand Opening is on!"
    fill_in "What it says", with: "Enter your page by the **24th**."
    click_until(wait_for: "Announcement saved.") { click_button "Save" }

    visit root_path
    assert_text "The Grand Opening is on!"
  end
end
