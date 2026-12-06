require "test_helper"

class SignupsTest < ActiveSupport::TestCase
  test "with no date set, sign-ups are open and nobody's name is held" do
    doors_open_at(nil)

    assert Signups.open?
    assert_nil Signups.opening_day
    assert_not Signups.reservations_held?
  end

  test "they open at the date, and names are held for a week after" do
    opens = Time.utc(2027, 3, 1)
    doors_open_at(opens)

    assert_not Signups.open?(opens - 1.second)
    assert Signups.open?(opens)
    assert_equal "1 March 2027", Signups.opening_day
    assert Signups.reservations_held?(opens + 6.days)
    assert_not Signups.reservations_held?(opens + 7.days)
  end
end
