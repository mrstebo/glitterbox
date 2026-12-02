# Made-up upvotes for the lab network, so the home page's favourites (and
# Ranking's rules) have something to work on.
#
# Most people give a few upvotes over the last couple of months, mostly to
# profiles that are popular already, as people do. Each votes from their own
# made-up address in 198.18.0.0/15 (a range kept for testing), apart from a
# few households who share one.
#
# Then there's a ring: one person, a pile of brand new accounts and a few
# older ones, all on the same connection, voting for the same profile. It's
# what the moderators' Votes page is for.
class FriendGraphLab::Upvotes
  # From a range kept for documentation: the owner's connection, and a friend's.
  RING_ADDRESS = "203.0.113.66"
  FRIENDS_ADDRESS = "203.0.113.67"

  def initialize(voters: 0.6, most: 8, households: 0.04, seed: 2027, now: Time.current)
    @voters = voters
    @most = most
    @households = households
    @random = Random.new(seed)
    @now = now
  end

  def generate!
    self.class.remove!
    people = FriendGraphLab.members.joins(:user).pluck(:id, "users.id", :created_at).map { { id: _1, user_id: _2, joined: _3 } }
    targets = FriendGraphLab.members.on_home.pluck(:id, :created_at).shuffle(random: @random)
    joined = targets.to_h
    ip = addresses(people)

    # The first targets are the most popular: the 10th is liked about a tenth as often as the 1st.
    weights = targets.each_index.map { 1.0 / (it + 1)**0.9 }
    totals = weights.sum.then { |sum| weights.each_with_object([]) { |w, acc| acc << (acc.last || 0) + w / sum } }

    rows = people.select { @random.rand < @voters }.flat_map do |person|
      chosen = Array.new(@random.rand(1..@most)) { targets[totals.bsearch_index { it >= @random.rand } || -1].first }.uniq - [ person[:id] ]
      chosen.map do |profile_id|
        from = [ person[:joined], joined[profile_id], @now - Ranking::WINDOW ].max
        at = from + @random.rand(@now - from)
        { voter_id: person[:id], profile_id:, ip_address: ip[person[:user_id]], created_at: at, updated_at: at }
      end
    end
    rows.each_slice(5_000) { Upvote.insert_all!(it) }

    ring = plant_a_ring(targets.drop(40).first.first)
    count!
    scores = Ranking.refresh!(now: @now)
    { upvotes: Upvote.count, scored: scores.count { _2.positive? }, ring: }
  end

  def self.remove!
    ids = FriendGraphLab.members.ids
    ids.each_slice(5_000) { Upvote.where(voter_id: it).or(Upvote.where(profile_id: it)).delete_all }
    Session.where(user_id: FriendGraphLab.users.select(:id)).delete_all
    ring = FriendGraphLab.users.where("email_address LIKE ?", "%+ring@%")
    Profile.where(user_id: ring.select(:id)).delete_all
    ring.delete_all
  end

  private
    # Everyone's own address, except households, who share one.
    def addresses(people)
      people.each_with_index.with_object({}) do |(person, index), ip|
        shared = @random.rand < @households && index.positive?
        ip[person[:user_id]] = shared ? ip[people[index - 1][:user_id]] : "198.18.#{index / 256}.#{index % 256}"
      end
    end

    # A profile that's done nothing much, voted up from its owner's connection
    # by a dozen accounts from yesterday and a couple from last month, and by
    # two more from last month on a friend's connection.
    def plant_a_ring(target_id)
      target = Profile.find(target_id)
      Session.create!(user: target.user, ip_address: RING_ADDRESS, created_at: @now - 2.days)
      digest = BCrypt::Password.create(SecureRandom.base58(24))
      accounts = 12.times.map { [ 1.day, RING_ADDRESS ] } + 2.times.map { [ 5.weeks, RING_ADDRESS ] } + 2.times.map { [ 5.weeks, FRIENDS_ADDRESS ] }

      accounts.each_with_index.map do |(age, address), n|
        username = "#{target.username.first(18)}-fan-#{n + 1}"
        user = User.create!(email_address: "#{username}+ring@#{FriendGraphLab::EMAIL_DOMAIN}", password_digest: digest, created_at: @now - age)
        voter = Profile.insert_all!([ { user_id: user.id, username:, display_name: "#{target.display_name_text.first(20)} fan #{n + 1}", created_at: @now - age, updated_at: @now - age } ], returning: :id).rows.flatten.first
        at = @now - @random.rand(age.to_i / 2).seconds
        Upvote.insert_all!([ { voter_id: voter, profile_id: target.id, ip_address: address, created_at: at, updated_at: at } ])
      end
      { target: target.username, accounts: accounts.size }
    end

    def count!
      Profile.update_all("upvotes_count = (SELECT COUNT(*) FROM upvotes WHERE upvotes.profile_id = profiles.id)")
    end
end
