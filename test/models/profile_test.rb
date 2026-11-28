require "test_helper"

class ProfileTest < ActiveSupport::TestCase
  def profile_with(username)
    Profile.new(user: users(:two), username: username, display_name: "Someone")
  end

  test "usernames are lowercased and trimmed" do
    assert_equal "stebo-2", profile_with("  StEbO-2 ").username
  end

  test "usernames must work as a subdomain" do
    %w[ab -stebo stebo- st_ebo st.ebo stébo].each do |username|
      assert_not profile_with(username).valid?, "#{username.inspect} should be invalid"
    end
    assert profile_with("x" * 30).tap { it.user = User.new(email_address: "x@example.com", password: "password") }.valid?
    assert_not profile_with("x" * 31).valid?
  end

  test "reserved usernames are not allowed" do
    assert_includes profile_with("admin").tap(&:valid?).errors[:username], "is already taken"
  end

  test "usernames are unique" do
    assert_not profile_with("STEBO").valid?
  end

  test "changing one part of the theme keeps the rest" do
    profile = profiles(:one)
    profile.update!(theme: { accent: "#00ffff" })
    profile.update!(theme: { pattern: "stripes" })

    assert_equal "#00ffff", profile.reload.theme.accent
    assert_equal "stripes", profile.theme.pattern
  end

  test "an invalid theme stops the profile saving" do
    profile = profiles(:one)

    assert_not profile.update(theme: { accent: "red" })
    assert_includes profile.errors[:"theme.accent"], "Accent must be a colour like #ff00ff"
  end

  test "moods come from the list" do
    assert profiles(:one).tap { it.mood = "nostalgic" }.valid?
    assert_not profiles(:one).tap { it.mood = "evil" }.valid?
  end

  test "interests keep only the known headings" do
    profile = profiles(:one)
    profile.interests = { "music" => " Emo ", "secret" => "nope" }

    assert_equal "Emo", profile.interests["music"]
    assert_not_includes profile.interests.keys, "secret"
  end

  test "interests have a length limit" do
    profile = profiles(:one)
    profile.interests = { "books" => "x" * 501 }

    assert_not profile.valid?
    assert profile.errors[:"interests.books"].any?
  end

  test "now playing has to be a link we recognise" do
    assert profiles(:one).tap { it.now_playing_url = "https://youtu.be/dQw4w9WgXcQ" }.valid?
    assert_not profiles(:one).tap { it.now_playing_url = "https://evil.example/song.mp3" }.valid?
  end

  test "new profiles start out friends with Daisy, at the top of their Top 8" do
    user = User.create!(email_address: "new@example.com", password: "glitter123")
    profile = user.create_profile!(username: "newbie", display_name: "Newbie")

    assert profile.friends_with?(profiles(:daisy))
    assert profiles(:daisy).friends_with?(profile)
    assert_equal %w[daisy], profile.top_friends.pluck(:username)
  end

  test "the Top 8 can only hold friends, and only 8 of them" do
    profile = profiles(:one)

    assert_not profile.update(top_friend_usernames: %w[tom])
    assert profile.errors[:top_friend_usernames].first.include?("tom")

    Friendship.create_between!(profile, profiles(:two))
    assert profile.update(top_friend_usernames: %w[tom])
    assert_equal %w[tom], profile.top_friends.pluck(:username)

    assert_not profile.update(top_friend_usernames: (1..9).map { "friend#{it}" })
  end

  test "the Top 8 keeps its order" do
    profile = profiles(:one)
    Friendship.create_between!(profile, profiles(:two))
    Friendship.create_between!(profile, profiles(:daisy))

    profile.update!(top_friend_usernames: %w[tom daisy])
    assert_equal %w[tom daisy], profile.reload.top_friends.pluck(:username)

    profile.update!(top_friend_usernames: %w[daisy tom])
    assert_equal %w[daisy tom], profile.reload.top_friends.pluck(:username)
  end
end
