class RegistrationsController < InertiaController
  allow_unauthenticated_access
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_registration_path, alert: "Try again later." }
  # Before the doors open, there's the waitlist instead (see Signups).
  before_action :doors_open

  def new
    # The waitlist's "doors are open" email links here with your username.
    render inertia: "registrations/new", props: { username: params[:username].to_s.first(30) }
  end

  def create
    user = User.new(params.permit(:email_address, :password))
    user.build_profile(username: params[:username], display_name: params[:username])

    if user.save
      # Their place on the waitlist (if they had one) has done its job.
      WaitlistEntry.where(email: user.email_address).delete_all
      start_new_session_for user
      redirect_to edit_profile_path, notice: "Welcome to Glitterbox! ✨"
    else
      redirect_to new_registration_path, inertia: { errors: errors_for(user) }
    end
  end

  private
    def doors_open
      return if Signups.open?

      redirect_to root_path, alert: "Glitterbox opens on #{Signups.opening_day}. Join the waitlist to hold your username!"
    end

    # Profile errors come back as "profile.username", but the form just has "username".
    def errors_for(user)
      user.errors.to_hash(true).transform_keys { |key| key.to_s.delete_prefix("profile.") }
    end
end
