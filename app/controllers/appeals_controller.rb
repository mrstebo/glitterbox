# Asking a person to look again at something that was hidden. It sends the
# case back to the moderation queue, marked as an appeal.
class AppealsController < InertiaController
  def create
    kase = Current.user.profile.moderation_cases.find(params[:case_id])
    return redirect_to(edit_profile_path, alert: "That can't be appealed.") unless kase.appealable?

    ModerationCase.transaction do
      kase.create_appeal!(note: params[:note].to_s.strip.presence)
      kase.update!(state: "open")
    end
    redirect_to edit_profile_path, notice: "Thanks. A moderator will look at it again."
  end
end
