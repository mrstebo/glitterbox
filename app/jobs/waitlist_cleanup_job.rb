# Keeps the waitlist to what it needs: unconfirmed entries go after a day,
# and once the doors have been open a month, the whole list goes.
class WaitlistCleanupJob < ApplicationJob
  queue_as :default

  def perform(now = Time.current)
    WaitlistEntry.unconfirmed.where(created_at: ...(now - WaitlistEntry::CONFIRM_WITHIN)).delete_all
    WaitlistEntry.delete_all if Signups.opens_at && now >= Signups.opens_at + WaitlistEntry::KEEP_FOR
  end
end
