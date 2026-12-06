# Posting a bulletin to all your friends, taking one back, and reporting one.
class BulletinsController < InertiaController
  def create
    bulletin = profile.bulletins.new(body: params[:body])
    if bulletin.save
      redirect_to root_path, notice: "Bulletin posted! Your friends will see it once it's been checked (usually in a few seconds)."
    else
      redirect_to root_path, inertia: { errors: { bulletin: bulletin.errors.full_messages } }
    end
  end

  def destroy
    profile.bulletins.find(params[:id]).destroy
    redirect_to root_path, notice: "Bulletin deleted."
  end

  # You can only report a bulletin you can see, and only once.
  def report
    bulletin = Bulletin.for(profile).where.not(profile:).find(params[:id])
    kase = bulletin.moderation_cases.waiting.first ||
      bulletin.moderation_cases.create!(profile: bulletin.profile, subject: "bulletin", source: "report", snapshot: bulletin.body)
    if kase.reports.exists?(reporter: profile)
      redirect_to root_path, notice: "You've already reported that bulletin. A moderator will look at it."
    else
      kase.reports.create!(reporter: profile, reason: Report::REASONS.key?(params[:reason]) ? params[:reason] : "other", note: params[:note].to_s.first(500))
      redirect_to root_path, notice: "Thanks for telling us. A moderator will look at it."
    end
  end

  private
    def profile = Current.user.profile
end
