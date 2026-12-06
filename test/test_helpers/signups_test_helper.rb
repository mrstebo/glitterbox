# Tests start with sign-ups open (no SIGNUPS_OPEN_AT), whatever the
# environment says; doors_open_at sets a date for one test.
module SignupsTestHelper
  def self.included(base)
    base.setup do
      @signups_were = Rails.configuration.x.signups_open_at
      Rails.configuration.x.signups_open_at = nil
    end
    base.teardown { Rails.configuration.x.signups_open_at = @signups_were }
  end

  def doors_open_at(time)
    Rails.configuration.x.signups_open_at = time
  end
end
