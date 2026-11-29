namespace :moderation do
  desc "Add a picture to the block list, by its fingerprint: moderation:block[path,note]"
  task :block, %i[path note] => :environment do |_, args|
    fingerprint = Moderation::PictureHash.fingerprint(args.fetch(:path))
    BlockedPicture.create!(fingerprint:, note: args[:note])
    puts "Blocked #{fingerprint}. The picture itself isn't stored."
  end

  desc "Check everyone's text now (the made-up network skips the usual checks when it's made)"
  task check_text: :environment do
    total = Profile.count
    Profile.find_each.with_index(1) do |profile, n|
      TextCheckJob.perform_now(profile.id)
      print "\r#{n}/#{total}" if (n % 500).zero? || n == total
    end
    hidden = Profile.pluck(:hidden_parts).count(&:present?) # JSON, so count in Ruby
    puts "\n#{ModerationCase.waiting.count} waiting for a person, #{hidden} profiles with something hidden."
  end

  desc "Show what the classifier makes of some pictures and words: PICTURES=\"a.png|b.jpg\" WORDS=\"hi|ur an idiot\""
  task scores: :environment do
    classifier = Moderation.classifier
    ENV["PICTURES"].to_s.split("|").each do |path|
      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      score = classifier.picture(path)["nsfw"]
      took = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - started) * 1000).round
      puts format("%-46s nsfw %.3f  %-6s %dms", File.basename(path), score, Moderation::PICTURES.verdict(score), took)
    end
    ENV["WORDS"].to_s.split("|").each do |words|
      scores = classifier.text(words)
      worst = scores.max_by(&:last) || [ "-", 0 ]
      puts format("%-46s %-7s %.3f  %s", words.inspect, worst[0], worst[1], Moderation.text_verdict(scores))
    end
  end
end
