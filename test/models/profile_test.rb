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
end
