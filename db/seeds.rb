# Glitterbox's "Tom": Daisy, everyone's first friend. New profiles befriend her
# automatically (see Profile#befriend_the_first_friend). This also befriends any
# profiles that were made before she existed. Safe to run more than once.

daisy_user = User.find_or_create_by!(email_address: "daisy@glitterbox.example") do |user|
  user.password = SecureRandom.base58(24) # nobody signs in as Daisy
end

daisy = daisy_user.profile || daisy_user.create_profile!(username: Profile::FIRST_FRIEND, display_name: "Daisy 🐾")

daisy.update!(
  show_on_home: true, # everyone's first friend is always on the home page
  about_me: "Woof! I'm Daisy, everyone's first friend on Glitterbox. 🐾<br><br>" \
            "I like <b>walks</b>, naps in the sun, and anyone holding a treat.",
  mood: "happy",
  interests: {
    "general" => "Walks, naps, squeaky toys, sitting on the sofa I'm not allowed on",
    "music" => "Whatever's playing when the treats come out",
    "movies" => "Anything with a dog in it (the dog had better be OK)",
    "books" => "I mostly chew them"
  },
  # Matching the photo: her purple collar, and the teal wall behind her.
  theme: { accent: "#b37dff", text: "#f2fbff", background: "#0b3a45", font: "rounded", pattern: "starfield" },
  layout: { "template" => "sidebar-right", "sections" => { "main" => %w[about_me interests], "side" => %w[mood top_friends] } }
)

def attach_avatar(profile, filename)
  return if profile.avatar.attached?

  path = Rails.root.join("db/seeds/avatars", filename)
  profile.avatar.attach(io: path.open, filename: filename, content_type: Marcel::MimeType.for(path))
end

attach_avatar(daisy, "daisy.jpg")

# Some made-up people to be friends with in development. Their pictures are
# drawings, not real people.
if Rails.env.development?
  [
    { username: "gaz", display_name: "[glow][b][c=7]Gaz[/c][/b][/glow]", mood: "chilled",
      theme: { accent: "#ff9a3c", text: "#fff4e6", background: "#2a1405", font: "typewriter", pattern: "stripes" } },
    { username: "becky", display_name: "[rainbow]BeCkY[/rainbow] [c=13]xox[/c]", mood: "hyper",
      theme: { accent: "#ff5fa2", text: "#fff0f6", background: "#2b0a1e", font: "comic", pattern: "glitter" } },
    { username: "sam", display_name: "[c=11]Sam[/c=9] [bounce=10]🎧[/bounce]", mood: "curious",
      theme: { accent: "#3ce7ff", text: "#eafcff", background: "#061a2b", font: "system", pattern: "sunset" } },
    { username: "joey", display_name: "[wave][c=9]Joey[/c=8][/wave]!!", mood: "excited",
      theme: { accent: "#9dff57", text: "#f4ffe9", background: "#0f2408", font: "rounded", pattern: "starfield" } }
  ].each do |person|
    profile = Profile.find_by(username: person[:username]) ||
      User.create!(email_address: "#{person[:username]}@glitterbox.example", password: "password")
          .create_profile!(username: person[:username], display_name: person[:display_name])
    # Their names use Messenger Plus! codes (see DisplayName).
    profile.update!(display_name: person[:display_name], mood: person[:mood], theme: person[:theme], show_on_home: true)
    attach_avatar(profile, "#{person[:username]}.png")
  end

  # Some friendships between them, so there are friends of friends to suggest.
  # (Stebo, if you've signed up as him, then finds Sam through Gaz and Becky.)
  people = Profile.where(username: %w[gaz becky sam joey]).index_by(&:username)
  [ %w[gaz becky], %w[gaz sam], %w[becky sam], %w[sam joey] ].each do |one, other|
    Friendship.create_between!(people[one], people[other]) unless people[one].friends_with?(people[other])
  end

  # Some upvotes between them, so there are favourites on the home page. Their
  # accounts are backdated, and they voted from their own made-up addresses
  # (from 192.0.2.0/24, a range kept for examples), or Ranking wouldn't count them.
  # If you've signed in as them in development, those sessions all come from
  # Docker's one address, so some votes still won't count. That's Ranking working.
  people.each_value { it.user.update_columns(created_at: 1.month.ago) if it.user.created_at > 1.month.ago }
  [ %w[gaz becky 2], %w[sam becky 5], %w[joey becky 9], %w[becky gaz 1], %w[sam gaz 12], %w[becky sam 3], %w[gaz joey 20] ].each do |voter, profile, days|
    Upvote.find_or_create_by!(voter: people[voter], profile: people[profile]) do |vote|
      vote.ip_address = "192.0.2.#{people.keys.index(voter) + 10}"
      vote.created_at = days.to_i.days.ago
    end
  end
  Ranking.refresh!

  # Competitions: a Valentine's one that's finished, and a Halloween one
  # that's open for votes, with everyone dressed up in its colours. (Their
  # entries are snapshots, so their real profiles stay as they are.)
  dress_up = lambda do |competition, profile, palette|
    entry = competition.entries.find_or_initialize_by(profile:)
    accent, text, background = palette
    entry.snapshot = CompetitionEntry.snapshot_of(profile).merge("theme" => profile.theme.to_h.merge("accent" => accent, "text" => text, "background" => background, "pattern" => competition.pattern))
    entry.copy_picture_from(profile)
    entry.save!
    entry
  end

  valentines = Competition.find_or_create_by!(slug: "be-mine") do |c|
    c.assign_attributes(title: "Be Mine", theme: "valentines", description: "Hearts, pinks and soppy songs.",
      entries_open_at: 3.weeks.ago, voting_opens_at: 2.weeks.ago, voting_closes_at: 10.days.ago)
  end
  unless valentines.finished?
    palettes = Competition::THEMES["valentines"][:palettes]
    entries = %w[becky gaz sam].each_with_index.to_h { |name, i| [ name, dress_up.(valentines, people[name], palettes[i]) ] }
    # Voting closed weeks ago, so these picks skip the "voting is open" check.
    { "joey" => "becky", "sam" => "becky", "gaz" => "becky", "becky" => "gaz" }.each do |voter, entry|
      valentines.votes.find_or_initialize_by(voter: people[voter])
        .tap { it.assign_attributes(entry: entries[entry], ip_address: "192.0.2.#{people.keys.index(voter) + 10}") }.save!(validate: false)
    end
    valentines.count!(now: valentines.voting_closes_at + 5.minutes)
  end

  halloween = Competition.find_or_create_by!(slug: "spooky-season") do |c|
    c.assign_attributes(title: "Spooky Season", theme: "halloween", description: "Cobwebs, pumpkins and your spookiest About me.",
      entries_open_at: 10.days.ago, voting_opens_at: 2.days.ago, voting_closes_at: 5.days.from_now)
  end
  palettes = Competition::THEMES["halloween"][:palettes]
  %w[gaz becky sam joey].each_with_index { |name, i| dress_up.(halloween, people[name], palettes[i % palettes.size]) } if halloween.entries.none?

  # Glitterbox's launch, long finished: everyone who entered is a founder.
  # Becky won it, and Gaz, Sam and Joey took part.
  launch = Competition.find_or_create_by!(slug: "grand-opening") do |c|
    c.assign_attributes(title: "Grand Opening", theme: "launch", description: "Glitterbox is open! Enter to be one of its founders.",
      entries_open_at: 26.days.ago, voting_opens_at: 3.weeks.ago, voting_closes_at: 2.weeks.ago)
  end
  unless launch.finished?
    palettes = Competition::THEMES["launch"][:palettes]
    entries = %w[becky gaz sam joey].each_with_index.to_h { |name, i| [ name, dress_up.(launch, people[name], palettes[i % palettes.size]) ] }
    { "gaz" => "becky", "joey" => "becky" }.each do |voter, entry|
      launch.votes.find_or_initialize_by(voter: people[voter])
        .tap { it.assign_attributes(entry: entries[entry], ip_address: "192.0.2.#{people.keys.index(voter) + 10}") }.save!(validate: false)
    end
    launch.count!(now: launch.voting_closes_at + 5.minutes)
  end
  # Joey wears his founder's gold, and Becky shows off her wins.
  people["joey"].update!(theme: people["joey"].theme.to_h.merge("pattern" => "founder"))
  becky_layout = people["becky"].layout.to_h
  unless becky_layout["sections"].values.flatten.include?("competitions")
    people["becky"].update!(layout: { "template" => "sidebar-right",
      "sections" => { "main" => becky_layout["sections"].values.flatten, "side" => %w[competitions] } })
  end

  # The home page: some news, some bulletins between friends, and view counts.
  Announcement.find_or_create_by!(title: "The Grand Opening is coming! 🚀") do |a|
    a.assign_attributes(starts_at: 1.day.ago,
      body: "<p>Enter the <b>Grand Opening</b> to become one of Glitterbox's <i>founders</i>, with a badge and a gold pattern of your own.</p>")
  end
  if Bulletin.none?
    [ [ "gaz", "Who's going to the gig on Saturday?? 🎸 Shout if you need a lift" ],
      [ "becky", "New layout is UP!!! Go look and tell me what you think xox" ],
      [ "sam", "Mixtape vol. 4 is done. You know where to find it 😎" ] ].each_with_index do |(name, body), i|
      people[name].bulletins.create!(body:, state: "shown", created_at: (i * 5 + 2).hours.ago)
    end
  end
  { "becky" => 1_284, "gaz" => 347, "sam" => 92, "joey" => 18 }.each { |name, views| people[name].update_columns(views_count: views) }

  # Two people on the waitlist (for trying the landing page with SIGNUPS_OPEN_AT set).
  { "waiting-wendy@example.com" => "wendy", "patient-pete@example.com" => "pete" }.each do |email, username|
    WaitlistEntry.find_or_create_by!(email:) { it.assign_attributes(username:, confirmed_at: 2.days.ago) }
  end

  # Moderation: a moderator (Stebo, if you've signed up as him, and a
  # made-up one), and a few things waiting in the queue.
  User.joins(:profile).where(profiles: { username: "stebo" }).update_all(moderator: true)
  mod = User.find_or_create_by!(email_address: "mod@glitterbox.example") { it.password = "password" }
  mod.update!(moderator: true)
  mod.profile || mod.create_profile!(username: "glitter-mod", display_name: "Glitter Mod")

  if ModerationCase.none?
    sam = people["sam"]
    kase = sam.moderation_cases.create!(subject: "profile", source: "report")
    kase.reports.create!(reporter: people["gaz"], reason: "spam", note: "He keeps sending everyone his mixtape")
    kase.reports.create!(reporter: people["becky"], reason: "spam", note: "MIXTAPE. AGAIN.")
    # Words the classifier will have opinions about, checked like any others.
    people["joey"].update!(about_me: "this band is sick!! seeing them on friday 🎸")
    people["becky"].update!(interests: people["becky"].interests.merge("general" => "my brother is such an idiot lol"))
  end
end

Profile.where.not(id: daisy.id).find_each do |profile|
  next if profile.friends_with?(daisy)

  Friendship.create_between!(profile, daisy)
  next_place = (profile.top_friend_places.maximum(:position) || 0) + 1
  profile.top_friend_places.create!(friend: daisy, position: next_place) if next_place <= TopFriend::LIMIT
end

puts "Daisy has #{daisy.friends.count} friends."

# Glitterbox needs at least one moderator. MODERATOR_EMAIL names them, and it's
# set on Northflank rather than here, so this public repo doesn't publish their
# email address. They sign up like anyone else first: production can't send
# password resets, so a made-up account would be one nobody could sign in to.
if (moderator_email = ENV["MODERATOR_EMAIL"].presence)
  if (moderator = User.find_by(email_address: moderator_email))
    moderator.update!(moderator: true)
    puts "MODERATOR_EMAIL's account is a moderator."
  else
    puts "Nobody has signed up with MODERATOR_EMAIL yet. Sign up, then run db:seed again."
  end
end
