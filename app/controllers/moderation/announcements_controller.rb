# Moderators write announcements for the home page: news, competitions,
# anything everyone should see. Each one shows between two dates.
class Moderation::AnnouncementsController < InertiaController
  before_action { raise ActiveRecord::RecordNotFound unless Current.user.moderator? }
  before_action :find_announcement, only: %i[ edit update ]

  def index
    render inertia: "moderation/announcements/index", props: {
      announcements: Announcement.order(starts_at: :desc).map do |a|
        { id: a.id, title: a.title, starts_at: a.starts_at.iso8601, ends_at: a.ends_at&.iso8601, current: a.current? }
      end
    }
  end

  def new = render_form(Announcement.new(starts_at: Time.current.beginning_of_hour))

  def create
    announcement = Announcement.new(announcement_params.merge(created_by: Current.user))
    if announcement.save
      redirect_to moderation_announcements_path, notice: "Announcement saved."
    else
      redirect_to new_moderation_announcement_path, inertia: { errors: announcement.errors }
    end
  end

  def edit = render_form(@announcement)

  def update
    if @announcement.update(announcement_params)
      redirect_to moderation_announcements_path, notice: "Announcement saved."
    else
      redirect_to edit_moderation_announcement_path(@announcement), inertia: { errors: @announcement.errors }
    end
  end

  private
    def find_announcement
      @announcement = Announcement.find(params[:id])
    end

    def announcement_params
      params.permit(:title, :body, :starts_at, :ends_at)
    end

    def render_form(announcement)
      render inertia: "moderation/announcements/form", props: {
        announcement: announcement.as_json(only: %i[id title body]).merge(
          %w[starts_at ends_at].to_h { [ it, announcement[it]&.strftime("%Y-%m-%dT%H:%M") ] }
        ),
        editing: announcement.persisted?
      }
    end
end
