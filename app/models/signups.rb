# When people can make an account. Before the doors open (SIGNUPS_OPEN_AT,
# set on Northflank), the home page is a landing page with a waitlist, and
# registering is refused. With no date set, sign-ups are simply open.
module Signups
  # How long a waitlist reservation holds a username after the doors open.
  RESERVATIONS_LAST = 7.days

  module_function

  # config.x hands back an empty set of options for a setting that isn't
  # there, not nil, so only a real time counts.
  def opens_at
    value = Rails.configuration.x.signups_open_at
    value if value.is_a?(Time)
  end

  # e.g. "1 March 2027", in UK time.
  def opening_day = opens_at&.in_time_zone("London")&.strftime("%-d %B %Y")

  def open?(now = Time.current)
    opens_at.nil? || now >= opens_at
  end

  # Are waitlist usernames still held for their owners?
  def reservations_held?(now = Time.current)
    opens_at.present? && now < opens_at + RESERVATIONS_LAST
  end
end
