# How the waitlist is going, for moderators: how many people, when they
# joined, and the usernames they're holding. Never their email addresses.
class Moderation::WaitlistController < InertiaController
  before_action { raise ActiveRecord::RecordNotFound unless Current.user.moderator? }

  def index
    confirmed = WaitlistEntry.confirmed
    render inertia: "moderation/waitlist", props: {
      opens_at: Signups.opens_at&.iso8601,
      confirmed: confirmed.count,
      unconfirmed: WaitlistEntry.unconfirmed.count,
      # Confirmations per day, for the last 30 days.
      per_day: confirmed.where(confirmed_at: 30.days.ago..).group("date(confirmed_at)").count.sort.to_h,
      usernames: confirmed.order(confirmed_at: :desc).limit(200).pluck(:username)
    }
  end
end
