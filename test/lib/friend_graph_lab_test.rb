require "test_helper"

class FriendGraphLabTest < ActiveSupport::TestCase
  def small_network(size = 120, **options)
    FriendGraphLab::Network.new(size, group_size: 20, friends_in_group: 5, friends_elsewhere: 1, with_pictures: 0, **options)
  end

  test "makes a network where everyone is also friends with Daisy" do
    made = small_network.generate!

    assert_equal 120, FriendGraphLab.members.count
    assert_equal made[:friendships] * 2, Friendship.count
    assert_equal 120, profiles(:daisy).friends.count
  end

  test "every made-up profile is one the app would have accepted" do
    small_network(200).generate!

    FriendGraphLab.members.find_each do |profile|
      assert profile.valid?, "#{profile.username}: #{profile.errors.full_messages.to_sentence}"
      assert profile.now_playing, "#{profile.username}'s song isn't one we recognise" if profile.now_playing_url
      assert_includes profile.layout.sections.values.flatten, "about_me"
    end
  end

  test "none of the tricks in their About me survive" do
    small_network(300).generate!

    abouts = FriendGraphLab.members.pluck(:about_me)
    assert abouts.any? { it.include?("<script") }, "expected someone to try a script tag"
    abouts.each do |html|
      assert_no_match(/<(script|style|iframe|form|input|embed|object|svg|meta|base|div)\b|\bon\w+=|javascript:|data:|expression\(|style=|http:/i,
        AboutMeSanitizer.call(html))
    end
  end

  test "everyone has a Top 8 of their friends, usually with Daisy in it" do
    small_network.generate!

    FriendGraphLab.members.includes(:top_friends, :friends).each do |profile|
      assert_operator profile.top_friends.size, :<=, TopFriend::LIMIT
      assert (profile.top_friends - profile.friends).empty?, "#{profile.username}'s Top 8 has strangers in it"
    end
    with_daisy = FriendGraphLab.members.count { it.top_friends.include?(profiles(:daisy)) }
    assert_operator with_daisy, :>, 60
  end

  test "most people get one of the shared profile pictures" do
    small_network(40, with_pictures: 0.65).generate!

    pictured = FriendGraphLab.members.select { it.avatar.attached? }
    assert_operator pictured.size, :>, 15
    assert pictured.all? { it.avatar.blob.filename.to_s.start_with?(FriendGraphLab::Avatars::FILENAME_PREFIX) }
    assert_raises(Vips::Error, "SVG should be blocked again once the pictures are drawn") do
      Vips::Image.new_from_buffer(%(<svg xmlns="http://www.w3.org/2000/svg" width="1" height="1"/>), "")
    end
  end

  test "six degrees, without Daisy" do
    small_network.generate!

    report = FriendGraphLab::SixDegrees.new(graph: FriendGraph::Sql.new, samples: 50).run

    assert_operator report[:longest], :>, 2, "without Daisy, not everyone is 2 steps away"
    assert_equal 50, report[:steps].values.sum + report[:unconnected]
  end

  test "removes the made-up network" do
    small_network(30, with_pictures: 0.5).generate!
    someone = FriendGraphLab.members.first
    someone.moderation_cases.create!(subject: "profile", source: "report").reports.create!(reporter: FriendGraphLab.members.last, reason: "spam")
    FriendGraphLab::Network.remove!

    assert_equal 0, FriendGraphLab.members.count
    assert_equal 0, FriendGraphLab.users.count
    assert_equal 0, Friendship.count
    assert_equal 0, ActiveStorage::Attachment.where(record_type: "Profile").count
  end
end
