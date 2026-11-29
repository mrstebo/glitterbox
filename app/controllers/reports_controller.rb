# Reporting a profile. Like friend requests, this only happens on the app,
# where you're signed in: the "Report this profile" link on a profile just
# brings you here, and nothing is sent until you press the button.
class ReportsController < InertiaController
  rate_limit to: 10, within: 1.hour, only: :create, by: -> { Current.user.id },
    with: -> { redirect_to friends_path, alert: "That's a lot of reports. Our moderators will get to them, thank you!" }

  before_action :find_profile

  def new
    render inertia: "reports/new", props: {
      profile: {
        username: @profile.username,
        display_name: @profile.display_name_text,
        name: @profile.display_name_rich,
        profile_url: ProfileHost.url(@profile.username, request)
      },
      reasons: Report::REASONS,
      yourself: @profile == me,
      already_reported: Report.joins(:moderation_case).merge(@profile.moderation_cases.waiting).exists?(reporter: me)
    }
  end

  def create
    return redirect_to(new_report_path(username: @profile.username), alert: "You can't report yourself.") if @profile == me

    # All the reports about a profile go on one open case.
    kase = @profile.moderation_cases.waiting.find_or_create_by!(subject: "profile", source: "report")
    report = kase.reports.new(reporter: me, reason: params[:reason], note: params[:note].to_s.strip.presence)
    if report.save
      redirect_to new_report_path(username: @profile.username), notice: "Thanks for telling us."
    else
      redirect_to new_report_path(username: @profile.username), inertia: { errors: report.errors }
    end
  end

  private
    def me = Current.user.profile

    def find_profile
      @profile = Profile.find_by!(username: params[:username].to_s.downcase)
    end
end
