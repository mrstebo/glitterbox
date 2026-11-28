class RegistrationsController < InertiaController
  allow_unauthenticated_access
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_registration_path, alert: "Try again later." }

  def new
    render inertia: "registrations/new"
  end

  def create
    user = User.new(params.permit(:email_address, :password))
    user.build_profile(username: params[:username], display_name: params[:username])

    if user.save
      start_new_session_for user
      redirect_to edit_profile_path, notice: "Welcome to Glitterbox! ✨"
    else
      redirect_to new_registration_path, inertia: { errors: errors_for(user) }
    end
  end

  private
    # Profile errors come back as "profile.username", but the form just has "username".
    def errors_for(user)
      user.errors.to_hash(true).transform_keys { |key| key.to_s.delete_prefix("profile.") }
    end
end
