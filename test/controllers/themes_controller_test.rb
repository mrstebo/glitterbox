require "test_helper"

class ThemesControllerTest < ActionDispatch::IntegrationTest
  setup { host! "stebo.glitterbox-profiles.test" }

  test "it turns a theme into custom properties" do
    get "/theme.css", params: { accent: "#00ffff", text: "#ffffff", background: "#000000" }

    assert_equal "text/css", response.media_type
    assert_includes response.body, "--profile-accent: #00ffff;"
  end

  test "anything that isn't a valid theme gets the default" do
    get "/theme.css", params: { accent: "red; } body { display: none" }

    assert_includes response.body, "--profile-accent: #ff00ff;"
    assert_not_includes response.body, "display"
  end
end
