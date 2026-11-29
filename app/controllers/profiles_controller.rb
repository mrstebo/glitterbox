class ProfilesController < InertiaController
  def edit
    render inertia: "profiles/edit", props: {
      profile: profile.as_json(only: %i[username display_name about_me]),
      theme: profile.theme.to_h,
      widgets: {
        mood: profile.mood.to_s,
        interests: profile.interests,
        now_playing_url: profile.now_playing_url.to_s,
        layout: profile.layout.to_h,
        top_friend_usernames: profile.top_friends.pluck(:username)
      },
      friends: profile.friends.order(:username).map { { username: it.username, display_name: it.display_name_text, name: it.display_name_rich } },
      # The choices, from the same lists the models check against.
      moods: Profile::MOODS,
      interest_labels: Profile::INTERESTS,
      layout_templates: ProfileLayout::TEMPLATES,
      widget_labels: ProfileLayout::WIDGETS,
      section_labels: ProfileLayout::SECTIONS,
      default_theme: ProfileTheme.new.to_h,
      # The choices come from the same lists the model validates against.
      fonts: ProfileTheme::FONTS,
      patterns: ProfileTheme::PATTERNS,
      public_url: ProfileHost.url(profile.username, request),
      avatar_url: ProfileHost.avatar_url(profile, request),
      preview_url: ProfileHost.url(ProfileHost::PREVIEW, request)
    }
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
      params.permit(:display_name, :about_me, *Profile.widget_params, theme: ProfileTheme.attribute_names)
    end
end
