class ProfilesController < InertiaController
  def edit
    render inertia: "profiles/edit", props: {
      profile: profile.as_json(only: %i[username display_name about_me show_on_home]),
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
      seasonal: seasonal_props,
      public_url: ProfileHost.url(profile.username, request),
      avatar_url: ProfileHost.avatar_url(profile, request),
      preview_url: ProfileHost.url(ProfileHost::PREVIEW, request),
      moderation: moderation_props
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
    # Seasonal patterns you can pick (while their competition is running),
    # plus the one you're already using, if it's seasonal: you keep it. Then
    # any you've earned.
    def seasonal_props
      unlocked = ProfileTheme.unlocked_patterns
      kept = profile.theme.seasonal? && !unlocked.key?(profile.theme.pattern) ? [ profile.theme.pattern ] : []
      unlocked.map do |pattern, competition|
        details = competition.theme_details
        { pattern:, name: ProfileTheme::SEASONAL_PATTERNS[pattern], emoji: details[:emoji], competition: competition.title,
          slug: competition.slug, palettes: details[:palettes] }
      end + kept.map { { pattern: it, name: ProfileTheme::SEASONAL_PATTERNS[it], emoji: "✨", competition: nil, slug: nil, palettes: [] } } + perk_props
    end

    # Founders' own patterns, for good. Anyone already using one keeps it too.
    def perk_props
      perks = profile.founder? ? ProfileTheme::PERK_PATTERNS.keys : []
      perks |= [ profile.theme.pattern ] if profile.theme.perk?
      perks.map { { pattern: it, name: ProfileTheme::PERK_PATTERNS[it], emoji: "🚀", competition: nil, slug: nil, palettes: [] } }
    end

    def profile
      @profile ||= Current.user.profile
    end

    MODERATED_PARTS = {
      "avatar" => "Your profile picture",
      "about_me" => "Your About me",
      "display_name" => "Your display name (people see your username instead)",
      "interests" => "Your interests",
      "profile" => "Your profile is suspended"
    }.freeze

    # What's happened to your profile, so it's never a mystery: your new
    # picture's status, and anything hidden, with why, and an appeal button.
    def moderation_props
      cases = profile.moderation_cases.includes(:appeal, :actions).order(:created_at)
      pending = profile.pending_avatar.attached? && profile.pending_avatar.blob.id
      picture = if pending
        cases.any? { it.waiting? && it.blob_id == pending } ? "waiting" : "checking"
      end

      notices = cases.group_by { part_of(it) }.filter_map do |part, part_cases|
        kase = part_cases.last
        next unless %w[hidden suspended].include?(kase.outcome) || kase.appeal
        next if kase.outcome == "approved" && kase.appeal.nil?

        {
          case_id: kase.id,
          what: MODERATED_PARTS.fetch(part, "Part of your profile"),
          reason: kase.reason,
          appealable: kase.appealable?,
          appeal: kase.appeal && (kase.appeal.decided_at ? kase.appeal.outcome : "waiting")
        }
      end

      { picture:, notices: }
    end

    # Which part of the profile a case is about. A report is about the whole
    # profile, so it's whatever the moderator hid.
    def part_of(kase)
      return kase.subject unless kase.subject == "profile"

      action = kase.actions.last&.action.to_s
      action == "suspend" ? "profile" : action.delete_prefix("hide_").presence || "profile"
    end

    def profile_params
      params.permit(:display_name, :about_me, :show_on_home, *Profile.widget_params, theme: ProfileTheme.attribute_names)
    end
end
