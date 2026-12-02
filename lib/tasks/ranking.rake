namespace :ranking do
  desc "Bring every profile's upvote score up to date (RankingJob does this every 15 minutes)"
  task refresh: :environment do
    scores = Ranking.refresh!
    puts "#{scores.count { _2.positive? }} profiles have a score."
  end

  desc "Give the made-up network some upvotes, and plant a sock-puppet ring (development only)"
  task generate: :environment do
    abort "This replaces data, so it only runs in development" unless Rails.env.development?
    made = FriendGraphLab::Upvotes.new.generate!
    puts "Made #{made[:upvotes]} upvotes; #{made[:scored]} profiles have a score. The ring is voting for @#{made[:ring][:target]}."
  end

  desc "The top profiles: every upvote, the ones that count, and the score. ranking:scores[10]"
  task :scores, [ :top ] => :environment do |_, args|
    now = Time.current
    ranking = Ranking.new(Upvote.where(created_at: (now - Ranking::WINDOW)..), now:)
    top = Profile.where("upvote_score > 0").order(upvote_score: :desc).limit(Integer(args[:top] || 10))
    puts format("%-26s %6s %8s %7s  %s", "profile", "votes", "counted", "score", "not counted")
    top.each do |profile|
      votes = ranking.votes_for(profile.id)
      left_out = votes.reject(&:counted?).map(&:reason).tally.map { "#{_2} #{_1}" }.join(", ")
      puts format("%-26s %6d %8d %7.2f  %s", "@#{profile.username}".first(26), votes.size, votes.count(&:counted?), profile.upvote_score, left_out)
    end
  end
end
