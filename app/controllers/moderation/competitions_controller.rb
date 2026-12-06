# Moderators set competitions up: a title, a theme (which picks the seasonal
# pattern it unlocks), and when entries open, voting opens and voting closes.
# CompetitionJob does the rest. Moderators can also disqualify an entry, which
# takes it (and the votes for it) out of the competition.
class Moderation::CompetitionsController < InertiaController
  before_action { raise ActiveRecord::RecordNotFound unless Current.user.moderator? }
  before_action :find_competition, only: %i[ edit update disqualify ]

  def index
    render inertia: "moderation/competitions/index", props: {
      competitions: Competition.order(entries_open_at: :desc).map do |competition|
        { slug: competition.slug, title: competition.title, emoji: competition.theme_details[:emoji], phase: competition.phase,
          entries_open_at: competition.entries_open_at.iso8601, voting_closes_at: competition.voting_closes_at.iso8601,
          entries: competition.entries.count, votes: competition.votes.count }
      end
    }
  end

  def new
    render_form Competition.new(entries_open_at: 1.day.from_now.beginning_of_day, voting_opens_at: 8.days.from_now.beginning_of_day, voting_closes_at: 11.days.from_now.beginning_of_day)
  end

  def create
    competition = Competition.new(competition_params.merge(created_by: Current.user))
    if competition.save
      redirect_to moderation_competitions_path, notice: "#{competition.title} is set up."
    else
      redirect_to new_moderation_competition_path, inertia: { errors: competition.errors }
    end
  end

  def edit = render_form(@competition)

  def update
    if @competition.update(competition_params)
      redirect_to moderation_competitions_path, notice: "#{@competition.title} is saved."
    else
      redirect_to edit_moderation_competition_path(@competition), inertia: { errors: @competition.errors }
    end
  end

  def disqualify
    entry = @competition.entries.find(params[:entry_id])
    reason = params[:reason].to_s.strip
    return redirect_to(competition_path(@competition), alert: "Say why, so the entrant knows.") if reason.blank?

    entry.disqualify!(reason)
    @competition.count! if @competition.finished? # the places move up
    redirect_to competition_path(@competition), notice: "@#{entry.profile.username}'s entry is disqualified."
  end

  private
    def find_competition
      @competition = Competition.find_by!(slug: params[:slug])
    end

    def competition_params
      params.permit(:title, :slug, :description, :theme, :entries_open_at, :voting_opens_at, :voting_closes_at)
    end

    def render_form(competition)
      render inertia: "moderation/competitions/form", props: {
        competition: competition.as_json(only: %i[title slug description theme]).merge(
          %w[entries_open_at voting_opens_at voting_closes_at].to_h { [ it, competition[it]&.strftime("%Y-%m-%dT%H:%M") ] }
        ),
        editing: competition.persisted?,
        themes: Competition::THEMES.transform_values { { name: it[:name], emoji: it[:emoji], pattern: ProfileTheme::SEASONAL_PATTERNS[it[:pattern]], launch: it[:launch] == true } }
      }
    end
end
