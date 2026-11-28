class ProfilesController < InertiaController
  def edit
    render inertia: "profiles/edit", props: {
      profile: profile.as_json(only: %i[username display_name about_me]),
      public_url: public_profile_url(profile)
    }
  end

  def update
    if profile.update(params.permit(:display_name, :about_me))
      redirect_to edit_profile_path, notice: "Profile saved."
    else
      redirect_to edit_profile_path, inertia: { errors: profile.errors }
    end
  end

  private
    def profile
      @profile ||= Current.user.profile
    end
end
