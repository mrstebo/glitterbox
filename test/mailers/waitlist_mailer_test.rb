require "test_helper"

class WaitlistMailerTest < ActionMailer::TestCase
  setup do
    doors_open_at(1.month.from_now)
    @entry = WaitlistEntry.create!(email: "wendy@example.com", username: "wendy")
  end

  test "the confirmation has a link to confirm, and one to leave" do
    mail = WaitlistMailer.confirm(@entry)

    assert_equal [ "wendy@example.com" ], mail.to
    assert_equal [ "hello@glitterbox.page" ], mail.from
    assert_match "/waitlist/confirm/", mail.text_part.body.to_s
    assert_match "/waitlist/leave/", mail.html_part.body.to_s
    assert_match %r{\A<http://glitterbox\.test/waitlist/leave/.+>\z}, mail["List-Unsubscribe"].value
    assert_equal "List-Unsubscribe=One-Click", mail["List-Unsubscribe-Post"].value
  end

  test "already on the list only offers a confirm link if you haven't confirmed" do
    assert_match "/waitlist/confirm/", WaitlistMailer.already_on_the_list(@entry).text_part.body.to_s

    @entry.confirm!
    assert_no_match "/waitlist/confirm/", WaitlistMailer.already_on_the_list(@entry).text_part.body.to_s
  end

  test "the doors open email links to sign up with your name" do
    mail = WaitlistMailer.doors_open(@entry)

    assert_equal "Glitterbox is open! Come and claim @wendy", mail.subject
    assert_match "/registration/new?username=wendy", mail.text_part.body.to_s
  end
end
