require "test_helper"

class WaitlistEntryTest < ActiveSupport::TestCase
  setup { doors_open_at(1.month.from_now) }

  test "emails and usernames are tidied up, and usernames follow the profile rules" do
    entry = WaitlistEntry.create!(email: " Wendy@Example.COM ", username: " Wendy ")
    assert_equal [ "wendy@example.com", "wendy" ], [ entry.email, entry.username ]

    assert_not WaitlistEntry.new(email: "x@example.com", username: "no spaces").valid?
    assert_not WaitlistEntry.new(email: "y@example.com", username: "admin").valid?
  end

  test "a username that's a profile's, or held by someone confirmed, is taken" do
    assert_includes WaitlistEntry.new(email: "a@example.com", username: "stebo").tap(&:valid?).errors[:username], "is already taken"

    WaitlistEntry.create!(email: "first@example.com", username: "starlight", confirmed_at: Time.current)
    assert_includes WaitlistEntry.new(email: "second@example.com", username: "starlight").tap(&:valid?).errors[:username], "is already taken"
  end

  test "an unconfirmed entry doesn't hold its name" do
    WaitlistEntry.create!(email: "first@example.com", username: "starlight")

    assert WaitlistEntry.new(email: "second@example.com", username: "starlight").valid?
    assert_not WaitlistEntry.holding?("starlight")
  end

  test "a confirm link works once, and not after a day" do
    entry = WaitlistEntry.create!(email: "wendy@example.com", username: "wendy")
    token = entry.generate_token_for(:confirm)

    travel 25.hours do
      assert_nil WaitlistEntry.find_by_token_for(:confirm, token)
    end
    assert_equal entry, WaitlistEntry.find_by_token_for(:confirm, token)
    entry.confirm!
    assert_nil WaitlistEntry.find_by_token_for(:confirm, token)
  end

  test "a confirmed name blocks anyone else's profile until a week after the doors open" do
    WaitlistEntry.create!(email: "wendy@example.com", username: "wendy", confirmed_at: Time.current)
    someone_else = User.new(email_address: "not-wendy@example.com", password: "glitter123")
    someone_else.build_profile(username: "wendy", display_name: "Wendy")
    wendy = User.new(email_address: "wendy@example.com", password: "glitter123")
    wendy.build_profile(username: "wendy", display_name: "Wendy")

    assert_not someone_else.valid?
    assert_includes someone_else.errors[:"profile.username"], "is already taken"
    assert wendy.valid?, "Wendy can have her own name"

    travel_to Signups.opens_at + 8.days do
      assert someone_else.valid?, "after a week, anyone can"
    end
  end
end
