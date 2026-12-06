require "test_helper"

class WaitlistJobsTest < ActiveJob::TestCase
  include ActionMailer::TestHelper

  setup do
    @opens = Time.utc(2027, 3, 1)
    doors_open_at(@opens)
    @wendy = WaitlistEntry.create!(email: "wendy@example.com", username: "wendy", confirmed_at: @opens - 1.month)
    @pete = WaitlistEntry.create!(email: "pete@example.com", username: "pete")
  end

  test "nobody's told before the doors open" do
    travel_to(@opens - 1.hour) { assert_no_emails { WaitlistLaunchJob.perform_now } }
  end

  test "once they're open, everyone confirmed is told, once" do
    travel_to(@opens + 10.minutes) do
      assert_emails(1) { WaitlistLaunchJob.perform_now }
      assert_no_emails { WaitlistLaunchJob.perform_now }
    end
    assert @wendy.reload.notified_at
  end

  test "unconfirmed entries go after a day, and everything goes a month after the doors open" do
    travel_to(@pete.created_at + 2.days) { WaitlistCleanupJob.perform_now }
    assert_equal [ @wendy ], WaitlistEntry.all.to_a

    WaitlistCleanupJob.perform_now(@opens + 31.days)
    assert_equal 0, WaitlistEntry.count
  end
end
