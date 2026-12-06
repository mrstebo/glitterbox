require "test_helper"

class ProfileLayoutTest < ActiveSupport::TestCase
  test "no layout means the default one" do
    assert_equal ProfileLayout::DEFAULT, ProfileLayout.load({}).to_h
  end

  test "unknown templates fall back to one column" do
    assert_equal "single", ProfileLayout.load("template" => "three-columns", "sections" => { "main" => [ "mood" ] }).template
  end

  test "unknown, repeated and misplaced widgets are dropped" do
    layout = ProfileLayout.load(
      "template" => "sidebar-right",
      "sections" => { "main" => %w[about_me guestbook about_me], "side" => %w[mood], "footer" => %w[interests] }
    )

    assert_equal({ "main" => %w[about_me], "side" => %w[mood] }, layout.sections)
    assert_equal %w[interests now_playing top_friends competitions], layout.hidden
  end
end
