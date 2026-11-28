class ProfilesController < InertiaController
  def edit
    render inertia: "profiles/edit", props: {
      profile: profile.as_json(only: %i[username display_name about_me]),
      theme: profile.theme.to_h,
      default_theme: ProfileTheme.new.to_h,
      # The choices come from the same lists the model validates against.
      fonts: ProfileTheme::FONTS,
      patterns: ProfileTheme::PATTERNS,
      public_url: public_profile_url(profile)
    }
  end

  def preview
    render json: { html: AboutMeSanitizer.call(params[:about_me].to_s) }
  end

  def update
    if profile.update(profile_params)
      redirect_to edit_profile_path, notice: "Profile saved."
    else
      redirect_to edit_profile_path, inertia: { errors: profile.errors }
    end
  end

  private
    def profile
      @profile ||= Current.user.profile
    end

    def profile_params
      params.permit(:display_name, :about_me, theme: ProfileTheme.attribute_names)
    end
end
