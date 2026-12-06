# The moderation queue: everything waiting for a person to decide. Only
# moderators can see it; to everyone else it doesn't exist (a 404).
class Moderation::CasesController < InertiaController
  before_action { raise ActiveRecord::RecordNotFound unless Current.user.moderator? }

  def index
    cases = ModerationCase.waiting.includes(:reports, :appeal, :profile, actions: :moderator)
      .sort_by { |kase| [ kase.appeal ? 0 : 1, -kase.reports.size, kase.created_at ] }

    render inertia: "moderation/index", props: {
      cases: cases.map { case_props(it) },
      actions: ModerationCase::ACTIONS,
      decided_today: ModerationAction.where(moderator: Current.user, created_at: Time.current.all_day).count
    }
  end

  def decision
    kase = ModerationCase.waiting.find(params[:id])
    reason = params[:reason].to_s.strip
    if reason.blank? && params[:decision] != "approve" && params[:decision] != "dismiss"
      return redirect_to moderation_root_path, alert: "Say why, so the owner knows what they did wrong."
    end

    kase.decide!(params[:decision].to_s, moderator: Current.user, reason:)
    redirect_to moderation_root_path, notice: "Done: #{ModerationCase::ACTIONS[params[:decision]].downcase}."
  rescue ArgumentError
    redirect_to moderation_root_path, alert: "That isn't something a moderator can do."
  end

  # A held picture, for moderators' eyes only. It isn't on any public host yet.
  def picture
    blob = ModerationCase.find(params[:id]).picture or raise ActiveRecord::RecordNotFound
    variant = blob.variant(resize_to_limit: [ 400, 400 ], format: :webp, saver: { keep: :none })
    expires_in 5.minutes, public: false
    send_data variant.processed.download, type: "image/webp", disposition: "inline"
  end

  private
    def case_props(kase)
      profile = kase.profile
      {
        id: kase.id,
        subject: kase.subject,
        source: kase.source,
        opened_at: kase.created_at.iso8601,
        profile: {
          username: profile.username,
          name: profile.display_name_rich,
          profile_url: ProfileHost.url(profile.username, request),
          avatar_url: ProfileHost.avatar_url(profile, request)
        },
        picture_url: kase.blob_id && picture_moderation_case_path(kase),
        text: kase.snapshot || current_text(kase),
        scores: kase.scores.transform_values { it.is_a?(Numeric) ? it.round(3) : it },
        reports: kase.reports.map { { reason: Report::REASONS[it.reason], note: it.note, at: it.created_at.iso8601 } },
        appeal: kase.appeal && { note: kase.appeal.note, at: kase.appeal.created_at.iso8601 },
        history: kase.actions.map do
          { action: ModerationCase::ACTIONS[it.action], reason: it.reason, by: it.moderator&.profile&.username || "the classifier", at: it.created_at.iso8601,
            you: it.moderator_id == Current.user.id }
        end
      }
    end

    # For a reported profile, show what they've written as it is now.
    def current_text(kase)
      profile = kase.profile
      case kase.subject
      when "about_me", "profile" then Nokogiri::HTML5.fragment(AboutMeSanitizer.call(profile.about_me)).text.squish.presence
      when "display_name" then profile.display_name
      when "interests" then profile.interests.values.compact_blank.join(". ")
      when "bulletin" then kase.bulletin&.body
      end
    end
end
