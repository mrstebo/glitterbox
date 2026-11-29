require "test_helper"

# Profiles live on their own host, away from the app. These pin down which host
# answers what, and that profile hosts never set a cookie.
class ProfileHostsTest < ActionDispatch::IntegrationTest
  test "the app doesn't answer on a profile host" do
    host! "stebo.glitterbox-profiles.test"

    get "/session/new"
    assert_response :not_found

    get "/profile/edit"
    assert_response :not_found
  end

  test "old /u/ links redirect to the profile's own host" do
    host! "glitterbox.test"

    get "/u/StEbO"

    assert_redirected_to "http://stebo.glitterbox-profiles.test/"
    assert_equal 301, response.status
  end

  test "the app has a content security policy too" do
    host! "glitterbox.test"

    get "/"

    policy = response.headers["Content-Security-Policy"]
    assert_includes policy, "script-src 'self'"
    assert_includes policy, "frame-src *.glitterbox-profiles.test:*"
  end

  test "a profile host never sets a cookie, even with forgery protection on" do
    # Forgery protection is off in tests by default, which hides the problem:
    # with it on, inertia_rails sets an XSRF-TOKEN cookie on any HTML response.
    with_forgery_protection do
      host! "stebo.glitterbox-profiles.test"
      get "/"
    end

    assert_response :success
    assert_nil response.headers["Set-Cookie"]
  end

  test "previews only render inside the editor's iframe" do
    host! "preview.glitterbox-profiles.test"
    preview = { username: "stebo", display_name: "Previewing", about_me: "<b>Hi</b>" }

    post "/", params: preview, headers: { "Sec-Fetch-Dest" => "document" }
    assert_response :forbidden, "a top-level visit gets nothing"

    post "/", params: preview, headers: { "Sec-Fetch-Dest" => "iframe" }
    assert_response :success
    assert_select "h1", "Previewing"
    assert_select "nav.glitterbox-bar", count: 0, message: "the editor already has a way back"
    assert_includes response.headers["Content-Security-Policy"], "frame-ancestors http://glitterbox.test:*"
  end

  test "previews are allowed when the browser doesn't say where they're going" do
    # Browsers only send Sec-Fetch-Dest to secure origins (https or localhost).
    host! "preview.glitterbox-profiles.test"

    post "/", params: { username: "stebo", display_name: "Previewing" }

    assert_response :success
  end

  private
    def with_forgery_protection
      original = ActionController::Base.allow_forgery_protection
      ActionController::Base.allow_forgery_protection = true
      yield
    ensure
      ActionController::Base.allow_forgery_protection = original
    end
end
