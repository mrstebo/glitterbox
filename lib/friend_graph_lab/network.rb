# A made-up network of people, shaped a bit like a real one: people are in
# groups (a school, a band, a forum) and most of their friends are in the same
# group, with a few from anywhere. Everyone is friends with Daisy, too.
class FriendGraphLab::Network
  def initialize(size, group_size: 50, friends_in_group: 12, friends_elsewhere: 3, seed: 2027)
    @size = size
    @group_size = group_size
    @friends_in_group = friends_in_group
    @friends_elsewhere = friends_elsewhere
    @random = Random.new(seed)
  end

  def generate!
    self.class.remove!
    ids = create_people
    pairs = choose_friendships(ids)
    if (daisy = FriendGraph.first_friend_id)
      ids.each { pairs << [ daisy, it ].minmax }
    end
    save_friendships(pairs)
    { people: ids.size, friendships: pairs.size }
  end

  def self.remove!
    ids = FriendGraphLab.members.pluck(:id)
    ids.each_slice(5_000) do |slice|
      Friendship.where(profile_id: slice).or(Friendship.where(friend_id: slice)).delete_all
      TopFriend.where(profile_id: slice).or(TopFriend.where(friend_id: slice)).delete_all
      FriendRequest.where(requester_id: slice).or(FriendRequest.where(recipient_id: slice)).delete_all
    end
    FriendGraphLab.members.delete_all
    User.where("email_address LIKE ?", "#{FriendGraphLab::USERNAME_PREFIX}%").delete_all
  end

  private
    # insert_all skips validations and callbacks (including befriending Daisy,
    # which we do ourselves), which is what makes 10,000 people quick to add.
    def create_people
      digest = BCrypt::Password.create(SecureRandom.base58(24)) # nobody signs in as these
      (1..@size).each_slice(1_000).flat_map do |numbers|
        user_ids = User.insert_all!(
          numbers.map { { email_address: "#{username(it)}@glitterbox.example", password_digest: digest } },
          returning: :id
        ).rows.flatten
        Profile.insert_all!(
          numbers.zip(user_ids).map { |n, user_id| { user_id:, username: username(n), display_name: "Member #{n}" } },
          returning: :id
        ).rows.flatten
      end
    end

    def username(number) = format("#{FriendGraphLab::USERNAME_PREFIX}%05d", number)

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
end
