# Joining the waitlist before the doors open, confirming, and leaving.
#
# The page always says the same thing after you join, whether or not the
# address was already on the list: otherwise anyone could type in an email
# and find out whether that person's waiting. The email says the rest.
class WaitlistsController < InertiaController
  allow_unauthenticated_access
  rate_limit to: 5, within: 1.hour, only: :create, with: -> { redirect_to root_path, alert: "That's a lot of tries. Have a break and try again later." }
  # Mail apps' one-click unsubscribe POSTs here, with no form token.
  skip_forgery_protection only: :destroy

  def create
    redirect_to root_path, alert: "Sign-ups are open! You can make your account now." and return if Signups.open?
    # The honeypot: a field people never see, but form-filling bots do.
    redirect_to root_path, notice: CHECK_YOUR_EMAIL and return if params[:website].present?
    unless params[:consent] == "1"
      redirect_to root_path, inertia: { errors: { consent: [ "Tick the box so we can email you" ] } } and return
    end

    email = params[:email].to_s.strip.downcase
    if (existing = WaitlistEntry.find_by(email:))
      WaitlistMailer.already_on_the_list(existing).deliver_later
      redirect_to root_path, notice: CHECK_YOUR_EMAIL
    else
      entry = WaitlistEntry.new(email:, username: params[:username])
      if entry.save
        WaitlistMailer.confirm(entry).deliver_later
        redirect_to root_path, notice: CHECK_YOUR_EMAIL
      else
        redirect_to root_path, inertia: { errors: entry.errors.to_hash(true) }
      end
    end
  end

  def confirm
    entry = WaitlistEntry.find_by_token_for(:confirm, params[:token])
    if entry.nil?
      redirect_to root_path, alert: "That link has run out, or it's already been used up. Join the waitlist again to get a new one."
    elsif !entry.valid?
      # Someone else confirmed the same username first.
      entry.destroy
      redirect_to root_path, alert: "Sorry, someone else got @#{entry.username} first. Join again with a different username."
    else
      entry.confirm!
      redirect_to root_path, notice: "You're on the list, and @#{entry.username} is yours until a week after the doors open. ✨"
    end
  end

  # A page with a button, not a link that deletes: mail scanners follow links.
  def show
    entry = WaitlistEntry.find_by_token_for(:unsubscribe, params[:token])
    render inertia: "waitlist/leave", props: { token: params[:token], username: entry&.username }
  end

  def destroy
    WaitlistEntry.find_by_token_for(:unsubscribe, params[:token])&.destroy
    redirect_to root_path, notice: "You've left the waitlist, and we've deleted your email address."
  end

  CHECK_YOUR_EMAIL = "Check your email! We've sent you a link to confirm your place."
end
