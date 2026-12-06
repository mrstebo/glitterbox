require "test_helper"

class ProfileViewsTest < ActionDispatch::IntegrationTest
  BROWSER = { "User-Agent" => "Mozilla/5.0 (Macintosh) Firefox/130.0" }

  setup do
    Rails.cache.clear
    host! "stebo.glitterbox-profiles.test"
  end

  def views = profiles(:one).reload.views_count

  test "a visitor counts once a day, and no cookie is set" do
    2.times { get "/", headers: BROWSER }

    assert_equal 1, views
    assert_nil response.headers["Set-Cookie"]

    travel(1.day) { get "/", headers: BROWSER }
    assert_equal 2, views
  end

  test "different visitors count separately" do
    get "/", headers: BROWSER
    get "/", headers: BROWSER, env: { "REMOTE_ADDR" => "203.0.113.9" }

    assert_equal 2, views
  end

  test "bots don't count" do
    get "/", headers: { "User-Agent" => "Googlebot/2.1" }
    get "/"

    assert_equal 0, views
  end

  test "nothing that could identify a visitor is kept" do
    get "/", headers: BROWSER

    key = Rails.cache.instance_variable_get(:@data).keys.grep(/profile-view/).sole
    assert_no_match "127.0.0.1", key
  end

  test "suspended profiles don't count" do
    profiles(:one).update_columns(suspended_at: Time.current)
    get "/", headers: BROWSER

    assert_equal 0, views
  end
end
