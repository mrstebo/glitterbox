# Themed competitions: what's on, what's coming up, and the hall of fame, and
# a page for each, where you can enter and see the entries. Voting happens in
# CompetitionVotesController.
class CompetitionsController < InertiaController
  allow_unauthenticated_access only: %i[ index show ]
  before_action :find_competition, except: :index

  def index
    render inertia: "competitions/index", props: {
      running: Competition.running.order(:voting_closes_at).map { summary(it) },
      upcoming: Competition.upcoming.order(:entries_open_at).map { summary(it) },
      # The hall of fame: everyone who's placed, newest competitions first.
      finished: Competition.finished.order(finished_at: :desc).limit(12).includes(entries: { picture_attachment: :blob, profile: [] }).map do |competition|
        summary(competition).merge(winners: competition.entries.placed.map { entry_props(it) })
      end
    }
  end

  def show
    entries = @competition.entries.standing.includes(:profile, picture_attachment: :blob)
    # While people are voting, everyone sees the entries in a different order,
    # so being first on the page isn't an advantage. Afterwards, best first.
    entries = @competition.finished? ? entries.order(Arel.sql("place IS NULL, place, votes_counted DESC")) : entries.order(Arel.sql("RANDOM()"))

    render inertia: "competitions/show", props: {
      competition: summary(@competition).merge(description: @competition.description, palettes: @competition.theme_details[:palettes]),
      entries: entries.map { entry_props(it) },
      moderator: !!resume_session&.user&.moderator?,
      me: me && {
        entry: (entry = me.competition_entries.find_by(competition: @competition)) && entry_props(entry),
        pick: me.competition_votes.find_by(competition: @competition)&.competition_entry_id
      }
    }
  end

  # Entering, or entering again to take a new snapshot.
  def enter
    CompetitionEntry.enter!(@competition, me)
    redirect_to competition_path(@competition), notice: "You're in! This is how your profile will look to voters. ✨"
  rescue CompetitionEntry::CantEnter => error
    redirect_to competition_path(@competition), alert: error.message
  end

  def withdraw
    entry = me.competition_entries.find_by!(competition: @competition)
    return redirect_to(competition_path(@competition), alert: "Voting has started, so entries are fixed now.") unless @competition.entries?

    entry.destroy!
    redirect_to competition_path(@competition), notice: "Your entry has been withdrawn."
  end

  private
    def me = resume_session&.user&.profile

    def find_competition
      @competition = Competition.find_by!(slug: params[:slug])
    end

    def summary(competition)
      {
        slug: competition.slug,
        title: competition.title,
        theme: competition.theme,
        theme_name: competition.theme_details[:name],
        emoji: competition.theme_details[:emoji],
        pattern: ProfileTheme::SEASONAL_PATTERNS[competition.pattern],
        phase: competition.phase,
        entries_open_at: competition.entries_open_at.iso8601,
        voting_opens_at: competition.voting_opens_at.iso8601,
        voting_closes_at: competition.voting_closes_at.iso8601,
        entries: competition.entries.standing.count
      }
    end

    def entry_props(entry)
      {
        id: entry.id,
        card: ProfileCard.for_entry(entry, request),
        place: entry.place,
        votes: entry.competition.finished? ? entry.votes_counted : nil
      }
    end
end
