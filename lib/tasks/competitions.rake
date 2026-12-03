namespace :competitions do
  desc "Give the made-up network a Christmas competition, open for votes, with a ring (development only)"
  task generate: :environment do
    abort "This replaces data, so it only runs in development" unless Rails.env.development?
    made = FriendGraphLab::Competitions.new.generate!
    puts "Made #{made[:entries]} entries and #{made[:votes]} picks. The ring is voting for @#{made[:ring][:entrant]}."
  end

  desc "Move a competition on to its next phase now, for trying things out (development only): competitions:advance[slug]"
  task :advance, [ :slug ] => :environment do |_, args|
    abort "Development only" unless Rails.env.development?
    competition = Competition.find_by!(slug: args[:slug])
    now = Time.current
    case competition.phase
    when "upcoming" then competition.update_columns(entries_open_at: now - 1.minute)
    when "entries" then competition.update_columns(voting_opens_at: now - 1.minute)
    when "voting" then competition.update_columns(voting_closes_at: now - 1.minute)
    when "counting" then competition.count!
    else abort "#{competition.title} is finished"
    end
    puts "#{competition.title} is now #{competition.reload.phase}."
  end

  desc "Every entry's picks, the ones that count, and its place: competitions:results[slug]"
  task :results, [ :slug ] => :environment do |_, args|
    competition = Competition.find_by!(slug: args[:slug])
    by_entry = CompetitionCount.new(competition).by_entry
    rows = competition.entries.includes(:profile).map { [ it, by_entry.fetch(it.id, []) ] }.sort_by { |_, votes| -votes.count(&:counted?) }
    puts format("%-26s %6s %8s %6s  %s", "entry", "picks", "counted", "place", "not counted")
    rows.first(Integer(ENV.fetch("TOP", 8))).each do |entry, votes|
      left_out = votes.reject(&:counted?).map(&:reason).tally.map { "#{_2} #{_1}" }.join(", ")
      puts format("%-26s %6d %8d %6s  %s", "@#{entry.profile.username}".first(26), votes.size, votes.count(&:counted?), entry.place || "-", left_out)
    end
  end
end
