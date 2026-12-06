# Once the doors are open, tells everyone on the waitlist, once each. Runs
# every hour (config/recurring.yml), so it goes out within the hour.
class WaitlistLaunchJob < ApplicationJob
  queue_as :default

  def perform
    return unless Signups.opens_at && Signups.open?

    WaitlistEntry.to_notify.find_each do |entry|
      WaitlistMailer.doors_open(entry).deliver_now
      entry.update_column(:notified_at, Time.current)
    end
  end
end
