# A made-up network of people, shaped a bit like a real one: people are in
# groups (a school, a band, a forum) and most of their friends are in the same
# group, with a few from anywhere. Everyone is friends with Daisy, too.
#
# Each person gets a full profile (see MadeUpPerson), a Top 8, and most of
# them a profile picture, so their pages are worth visiting.
class FriendGraphLab::Network
  def initialize(size, group_size: 50, friends_in_group: 12, friends_elsewhere: 3, with_pictures: 0.65, seed: 2027)
    @size = size
    @group_size = group_size
    @friends_in_group = friends_in_group
    @friends_elsewhere = friends_elsewhere
    @with_pictures = with_pictures
    @random = Random.new(seed)
  end

  def generate!
    self.class.remove!
    ids = create_people
    pairs = choose_friendships(ids)
    daisy = FriendGraph.first_friend_id
    ids.each { pairs << [ daisy, it ].minmax } if daisy
    save_friendships(pairs)
    save_top_friends(ids, pairs, daisy)
    attach_pictures(ids)
    { people: ids.size, friendships: pairs.size }
  end

  def self.remove!
    FriendGraphLab::Competitions.remove!
    ids = FriendGraphLab.members.pluck(:id)
    ids.each_slice(5_000) do |slice|
      Friendship.where(profile_id: slice).or(Friendship.where(friend_id: slice)).delete_all
      TopFriend.where(profile_id: slice).or(TopFriend.where(friend_id: slice)).delete_all
      FriendRequest.where(requester_id: slice).or(FriendRequest.where(recipient_id: slice)).delete_all
      Upvote.where(voter_id: slice).or(Upvote.where(profile_id: slice)).delete_all
      entries = CompetitionEntry.where(profile_id: slice)
      CompetitionVote.where(voter_id: slice).or(CompetitionVote.where(competition_entry_id: entries.select(:id))).delete_all
      ActiveStorage::Attachment.where(record_type: "CompetitionEntry", record_id: entries.select(:id)).delete_all
      entries.delete_all
      # Moderation: their cases (and everything on them), and reports they made.
      cases = ModerationCase.where(profile_id: slice)
      Report.where(moderation_case_id: cases.select(:id)).or(Report.where(reporter_id: slice)).delete_all
      ModerationAction.where(moderation_case_id: cases.select(:id)).delete_all
      Appeal.where(moderation_case_id: cases.select(:id)).delete_all
      cases.delete_all
      # The pictures themselves are shared and kept for next time; only the links to them go.
      ActiveStorage::Attachment.where(record_type: "Profile", record_id: slice).delete_all
      Profile.where(id: slice).delete_all
    end
    FriendGraphLab.users.delete_all
  end

  private
    # insert_all skips validations and callbacks (including befriending Daisy,
    # which we do ourselves), which is what makes 10,000 people quick to add.
    # The lab's tests check every made-up profile would pass validation anyway.
    def create_people
      digest = BCrypt::Password.create(SecureRandom.base58(24)) # nobody signs in as these
      taken = Set.new(Profile.pluck(:username) + Profile::RESERVED_USERNAMES)
      people = Array.new(@size) { FriendGraphLab::MadeUpPerson.new(@random, taken) }

      people.each_slice(1_000).flat_map do |batch|
        profiles = batch.map(&:profile_attributes)
        user_ids = User.insert_all!(
          # Their accounts are as old as their profiles, so their upvotes count (see Ranking).
          profiles.map { { email_address: "#{it[:username]}@#{FriendGraphLab::EMAIL_DOMAIN}", password_digest: digest, created_at: it[:created_at] } },
          returning: :id
        ).rows.flatten
        Profile.insert_all!(profiles.zip(user_ids).map { |profile, user_id| profile.merge(user_id:) }, returning: :id).rows.flatten
      end
    end

    def choose_friendships(ids)
      pairs = Set.new
      ids.each_with_index do |id, index|
        group_start = index - (index % @group_size)
        group = ids[group_start, @group_size]
        group.sample(@friends_in_group, random: @random).each { pairs << [ id, it ].minmax unless it == id }
        ids.sample(@friends_elsewhere, random: @random).each { pairs << [ id, it ].minmax unless it == id }
      end
      pairs
    end

    def save_friendships(pairs)
      pairs.each_slice(5_000) do |slice|
        Friendship.insert_all!(slice.flat_map { |a, b| [ { profile_id: a, friend_id: b }, { profile_id: b, friend_id: a } ] })
      end
    end

    # Up to 8 friends each. Daisy starts at #1, and most people leave her there,
    # but some move her down, and a few take her out altogether.
    def save_top_friends(ids, pairs, daisy)
      friends = Hash.new { |hash, key| hash[key] = [] }
      pairs.each { |a, b| friends[a] << b; friends[b] << a }

      rows = ids.flat_map do |id|
        others = (friends[id] - [ daisy ]).sample(@random.rand(3..TopFriend::LIMIT), random: @random)
        chosen = case @random.rand
        when 0...0.65 then [ daisy, *others ]
        when 0.65...0.9 then others.dup.insert(@random.rand(1..others.size), daisy)
        else others
        end
        chosen.compact.first(TopFriend::LIMIT).each.with_index(1).map { |friend_id, position| { profile_id: id, friend_id:, position: } }
      end
      rows.each_slice(5_000) { TopFriend.insert_all!(it) }
    end

    def attach_pictures(ids)
      return if @with_pictures.zero?

      blobs = FriendGraphLab::Avatars.new.blobs
      rows = ids.select { @random.rand < @with_pictures }.map do |id|
        { name: "avatar", record_type: "Profile", record_id: id, blob_id: blobs[@random.rand(blobs.size)].id }
      end
      rows.each_slice(5_000) { ActiveStorage::Attachment.insert_all!(it) }
    end
end
