require "test_helper"

class ProfileThemeTest < ActiveSupport::TestCase
  test "missing values fall back to the defaults" do
    theme = ProfileTheme.load("pattern" => "glitter")

    assert_equal "glitter", theme.pattern
    assert_equal "#ff00ff", theme.accent
    assert theme.valid?
  end

  test "colours are tidied up" do
    assert_equal "#00ffaa", ProfileTheme.load(accent: " #00FFAA ").accent
  end

  test "colours have to be #rrggbb" do
    [ "red", "#fff", "#ff00ff; background: url(javascript:alert(1))", "rgb(255, 0, 0)", "" ].each do |value|
      assert_not ProfileTheme.load(accent: value).valid?, "#{value.inspect} should be rejected"
    end
  end

  test "fonts and patterns have to come from the lists" do
    assert_not ProfileTheme.load(font: "Wingdings").valid?
    assert_not ProfileTheme.load(pattern: "url(https://example.com/tracker.gif)").valid?
  end

  test "unknown keys are ignored" do
    assert_not_includes ProfileTheme.load("css" => "body { display: none }").to_h.keys, "css"
  end

  test "css variables only contain the colours" do
    assert_equal(
      { "--profile-accent" => "#ff00ff", "--profile-text" => "#f4f0ff", "--profile-background" => "#14002a" },
      ProfileTheme.new.css_variables
    )
  end
end
