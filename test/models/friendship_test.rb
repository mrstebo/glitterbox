require "test_helper"

class FriendshipTest < ActiveSupport::TestCase
  setup do
    @stebo = profiles(:one)
    @tom = profiles(:two)
  end

  test "a friendship is two rows, one in each direction" do
    assert_difference "Friendship.count", 2 do
      Friendship.create_between!(@stebo, @tom)
    end

    assert @stebo.friends_with?(@tom)
    assert @tom.friends_with?(@stebo)
  end

  test "if the second row can't be written, neither is" do
    Friendship.create!(profile: @tom, friend: @stebo) # a half-made friendship already there

    assert_no_difference "Friendship.count" do
      assert_raises(ActiveRecord::RecordNotUnique) { Friendship.create_between!(@stebo, @tom) }
    end
  end

  test "ending a friendship removes both rows, and both Top 8 places" do
    Friendship.create_between!(@stebo, @tom)
    @stebo.update!(top_friend_usernames: %w[tom])
    @tom.update!(top_friend_usernames: %w[stebo])

    Friendship.end_between!(@tom, @stebo)

    assert_not @stebo.friends_with?(@tom)
    assert_not @tom.friends_with?(@stebo)
    assert_empty @stebo.top_friends
    assert_empty @tom.top_friends
  end

  test "the database won't let you be your own friend" do
    assert_raises(ActiveRecord::StatementInvalid) do
      Friendship.insert!({ profile_id: @stebo.id, friend_id: @stebo.id, created_at: Time.current, updated_at: Time.current })
    end
  end
end
