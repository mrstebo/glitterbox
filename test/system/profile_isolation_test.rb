require "application_system_test_case"

# Profiles live on their own host with a strict Content Security Policy. These
# check the layers in a real browser: the sanitiser, the CSP behind it, and the
# app's cookies staying on the app's host. Everything here is harmless: the only
# "script" sets a flag.
class ProfileIsolationTest < ApplicationSystemTestCase
  PROBE = "<img src=x /onerror=\"window.__xssRan = true\">".freeze

  test "a script in About me doesn't run (the sanitiser)" do
    profiles(:one).update_column(:about_me, PROBE)

    visit profile_page_url("stebo")

    assert_nil evaluate_script("window.__xssRan")
  end

  test "even with a broken sanitiser, the CSP stops scripts running" do
    profiles(:one).update_column(:about_me, PROBE)

    with_a_broken_sanitizer do
      visit profile_page_url("stebo")

      assert_selector "img[onerror]", visible: :all # the handler really is on the page...
      assert_nil evaluate_script("window.__xssRan") # ...but the browser won't run it
    end
  end

  test "the app's cookies never reach a profile host" do
    with_forgery_protection do
      sign_in_through_the_browser(users(:one))
      assert_not_empty page.driver.browser.manage.all_cookies, "signed in on the app host"

      visit profile_page_url("stebo")

      assert_empty page.driver.browser.manage.all_cookies, "no cookies at all on the profile host"
      assert_equal "", evaluate_script("document.cookie")
    end
  end

  test "the editor previews unsaved changes from the preview host" do
    sign_in_through_the_browser(users(:one))
    visit edit_profile_path

    fill_in "Display name", with: "Not saved yet"

    within_frame("preview") { assert_selector "h1", text: "Not saved yet" }
    assert_equal "StEbO", profiles(:one).reload.display_name
  end

  test "now playing only loads the player when you press Play" do
    profiles(:one).update!(now_playing_url: "https://www.youtube.com/watch?v=dQw4w9WgXcQ")

    visit profile_page_url("stebo")

    assert_no_selector "now-playing iframe"
    click_button "Play on YouTube"
    assert_selector "now-playing iframe[src='https://www.youtube-nocookie.com/embed/dQw4w9WgXcQ']"
  end

  test "the preview can go full screen, at a real desktop width" do
    sign_in_through_the_browser(users(:one))
    visit edit_profile_path

    click_button "Full screen"
    assert_selector ".preview-frame.is-full-screen"
    assert_operator evaluate_script("document.querySelector('.preview-viewport iframe').offsetWidth"), :>=, 1280

    send_keys :escape
    assert_no_selector ".preview-frame.is-full-screen"
  end

  test "changing the layout updates the preview" do
    sign_in_through_the_browser(users(:one))
    visit edit_profile_path

    find("label.template", text: "Sidebar on the right").click

    within_frame("preview") { assert_selector ".profile[data-layout=sidebar-right]" }
  end

  private
    # Pretend AboutMeSanitizer has a bug and lets everything through.
    def with_a_broken_sanitizer
      original = AboutMeSanitizer.method(:call)
      AboutMeSanitizer.define_singleton_method(:call) { |html| html.to_s }
      yield
    ensure
      AboutMeSanitizer.define_singleton_method(:call, original)
    end

    # Forgery protection is off in tests by default, which would hide the
    # XSRF-TOKEN cookie inertia_rails sets when it's on.
    def with_forgery_protection
      original = ActionController::Base.allow_forgery_protection
      ActionController::Base.allow_forgery_protection = true
      yield
    ensure
      ActionController::Base.allow_forgery_protection = original
    end
end
