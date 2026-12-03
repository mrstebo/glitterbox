# A made-up Christmas competition for the lab network: forty people dressed
# up in snowfall and Christmas colours (in their entries only: snapshots), and
# a couple of thousand picks, mostly for the entries people like anyway.
#
# Plus a ring, like the upvotes one: a dozen accounts made after voting
# opened, and two older ones on the entrant's own connection, all picking the
# same entry. CompetitionCount shouldn't count any of them.
class FriendGraphLab::Competitions
  SLUG = "christmas-jumpers"
  RING_ADDRESS = "203.0.113.25" # from a range kept for documentation

  def initialize(entrants: 40, voters: 2_000, seed: 2027, now: Time.current)
    @entrants = entrants
    @voters = voters
    @random = Random.new(seed)
    @now = now
  end

  def generate!
    self.class.remove!
    competition = Competition.create!(slug: SLUG, title: "Christmas Jumpers", theme: "christmas",
      description: "Snow, tinsel and the most festive profile on Glitterbox.",
      entries_open_at: @now - 12.days, voting_opens_at: @now - 2.days, voting_closes_at: @now + 3.days)

    palettes = competition.theme_details[:palettes]
    entrants = FriendGraphLab.members.on_home.order(:id).includes(avatar_attachment: :blob).to_a.sample(@entrants, random: @random)
    entries = entrants.map do |profile|
      accent, text, background = palettes[@random.rand(palettes.size)]
      snapshot = CompetitionEntry.snapshot_of(profile)
      snapshot["theme"] = snapshot["theme"].merge("accent" => accent, "text" => text, "background" => background, "pattern" => "snowfall")
      at = competition.entries_open_at + @random.rand(competition.voting_opens_at - competition.entries_open_at)
      competition.entries.create!(profile:, snapshot:, created_at: at, updated_at: at).tap { it.copy_picture_from(profile) }
    end

    # Some entries are better than others.
    weights = entries.each_index.map { 1.0 / (it + 1)**0.8 }
    totals = weights.sum.then { |sum| weights.each_with_object([]) { |w, acc| acc << (acc.last || 0) + w / sum } }
    voters = FriendGraphLab.members.where.not(id: entrants.map(&:id)).order(:id).pluck(:id).sample(@voters, random: @random)
    rows = voters.each_with_index.map do |voter_id, index|
      entry = entries[totals.bsearch_index { it >= @random.rand } || -1]
      at = competition.voting_opens_at + @random.rand(@now - competition.voting_opens_at)
      { competition_id: competition.id, voter_id:, competition_entry_id: entry.id, ip_address: "198.18.#{100 + index / 256}.#{index % 256}", created_at: at, updated_at: at }
    end
    CompetitionVote.insert_all!(rows)

    ring = plant_a_ring(competition, entries[25])
    { entries: entries.size, votes: rows.size + ring[:accounts], ring: }
  end

  def self.remove!
    Competition.where(slug: SLUG).destroy_all
    ring = FriendGraphLab.users.where("email_address LIKE ?", "%+xmas@%")
    Profile.where(user_id: ring.select(:id)).delete_all
    ring.delete_all
  end

  private
    def plant_a_ring(competition, entry)
      owner = entry.profile
      Session.create!(user: owner.user, ip_address: RING_ADDRESS, created_at: @now - 1.day)
      digest = BCrypt::Password.create(SecureRandom.base58(24))
      accounts = 12.times.map { @now - 1.day } + 2.times.map { @now - 6.weeks }

      accounts.each_with_index do |joined, n|
        username = "#{owner.username.first(17)}-elf-#{n + 1}"
        user = User.create!(email_address: "#{username}+xmas@#{FriendGraphLab::EMAIL_DOMAIN}", password_digest: digest, created_at: joined)
        voter = Profile.insert_all!([ { user_id: user.id, username:, display_name: "Elf #{n + 1}", created_at: joined, updated_at: joined } ], returning: :id).rows.flatten.first
        at = @now - @random.rand(20.hours.to_i).seconds
        CompetitionVote.insert_all!([ { competition_id: competition.id, voter_id: voter, competition_entry_id: entry.id, ip_address: RING_ADDRESS, created_at: at, updated_at: at } ])
      end
      { entrant: owner.username, accounts: accounts.size }
    end
end
