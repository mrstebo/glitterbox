require "test_helper"

class WaitlistsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  setup { doors_open_at(1.month.from_now) }

  def join(email: "wendy@example.com", username: "wendy", consent: "1", **extra)
    post waitlist_path, params: { email:, username:, consent:, **extra }
  end

  test "joining sends a confirmation email" do
    assert_enqueued_email_with WaitlistMailer, :confirm, args: ->(args) { args.first.email == "wendy@example.com" } do
      join
    end

    assert_redirected_to root_path
    assert_equal WaitlistsController::CHECK_YOUR_EMAIL, flash[:notice]
    assert_not WaitlistEntry.sole.confirmed?
  end

  test "joining again with the same address looks exactly the same, but the email says so" do
    join
    assert_enqueued_email_with WaitlistMailer, :already_on_the_list, args: ->(args) { args.first.email == "wendy@example.com" } do
      join(username: "someone-else")
    end

    assert_equal WaitlistsController::CHECK_YOUR_EMAIL, flash[:notice]
    assert_equal 1, WaitlistEntry.count
  end

  test "you have to agree to the emails" do
    join(consent: "0")

    assert_equal 0, WaitlistEntry.count
  end

  test "bots that fill in the hidden field get the same answer, and nothing happens" do
    assert_no_enqueued_emails { join(website: "https://spam.example") }

    assert_equal WaitlistsController::CHECK_YOUR_EMAIL, flash[:notice]
    assert_equal 0, WaitlistEntry.count
  end

  test "it's rate limited" do
    5.times { |n| join(email: "wendy#{n}@example.com", username: "wendy#{n}") }
    join(email: "wendy6@example.com", username: "wendy6")

    assert_match "a lot of tries", flash[:alert]
    assert_equal 5, WaitlistEntry.count
  end

  test "once the doors are open, there's no waitlist" do
    doors_open_at(1.day.ago)
    join

    assert_equal 0, WaitlistEntry.count
  end

  test "confirming holds the name, and the link only works once" do
    join
    token = WaitlistEntry.sole.generate_token_for(:confirm)

    get confirm_waitlist_path(token:)
    assert_match "@wendy is yours", flash[:notice]
    assert WaitlistEntry.sole.confirmed?

    get confirm_waitlist_path(token:)
    assert_match "run out", flash[:alert]
  end

  test "if someone else confirmed the name first, you're told, and your entry goes" do
    join
    token = WaitlistEntry.sole.generate_token_for(:confirm)
    WaitlistEntry.create!(email: "quicker@example.com", username: "other", confirmed_at: Time.current).update_column(:username, "wendy")

    get confirm_waitlist_path(token:)

    assert_match "someone else got @wendy first", flash[:alert]
    assert_not WaitlistEntry.exists?(email: "wendy@example.com")
  end

  test "leaving deletes the entry, with a button rather than a link" do
    join
    token = WaitlistEntry.sole.generate_token_for(:unsubscribe)

    get leave_waitlist_path(token:)
    assert_response :success
    assert_equal 1, WaitlistEntry.count, "just opening the link doesn't delete anything"

    post leave_waitlist_path(token:)
    assert_equal 0, WaitlistEntry.count
  end
end
