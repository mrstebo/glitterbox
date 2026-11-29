require "test_helper"

class ProfileOnHomeTest < ActiveSupport::TestCase
  setup do
    @stebo, @tom = profiles(:one), profiles(:two)
    [ @stebo, @tom ].each { it.update_columns(show_on_home: true) }
  end

  test "only people who've said yes are on the home page" do
    @tom.update_columns(show_on_home: false)

    assert_includes Profile.on_home, @stebo
    assert_not_includes Profile.on_home, @tom
  end

  test "suspended profiles, and ones with something hidden, aren't featured" do
    @stebo.update_column(:suspended_at, Time.current)
    @tom.hide!(:about_me)

    assert_empty Profile.on_home.where(id: [ @stebo.id, @tom.id ])
  end

  test "nor are profiles waiting for a moderator" do
    @tom.moderation_cases.create!(subject: "profile", source: "report")

    assert_not_includes Profile.on_home, @tom
    assert_includes Profile.on_home, @stebo
  end
end
