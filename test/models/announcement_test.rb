require "test_helper"

class AnnouncementTest < ActiveSupport::TestCase
  test "an announcement shows between its dates, or for good with no end" do
    now = Time.current
    upcoming = Announcement.create!(title: "Soon", starts_at: now + 1.day)
    over = Announcement.create!(title: "Over", starts_at: now - 2.days, ends_at: now - 1.day)
    current = Announcement.create!(title: "Now", starts_at: now - 1.hour, ends_at: now + 1.day)
    forever = Announcement.create!(title: "Always", starts_at: now - 1.week)

    assert_equal [ current, forever ], Announcement.current.to_a
    assert_not upcoming.current?
    assert_not over.current?
  end

  test "it has to end after it starts, and its body is cleaned" do
    assert_not Announcement.new(title: "Hm", starts_at: Time.current, ends_at: 1.day.ago).valid?
    assert_equal "Hi <b>there</b>", Announcement.new(body: "Hi <b>there</b><script>alert(1)</script>").body_html
  end
end
