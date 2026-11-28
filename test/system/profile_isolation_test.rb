require "application_system_test_case"

# Proves the blocklist filter from AboutMeFilter is unsafe: a benign marker runs
# on the public profile page, and a page script can act as the signed-in viewer.
# These tests pin the vulnerability so the fix is provably a fix. Everything here
# is harmless: it sets a flag, or makes a read-only request for the viewer's own
# data. Nothing touches another account, and no worm is involved.
class ProfileXssTest < ApplicationSystemTestCase
  test "a script in a profile no longer runs" do
    # The same handler that got past the blocklist, now removed by the allowlist.
    profiles(:one).update_column(:about_me, "<img src=x /onerror=\"window.__xssRan = true\">")

    visit public_profile_path("stebo")

    assert_nil evaluate_script("window.__xssRan"),
      "the onerror handler must not run once About me is sanitised"
  end

  test "same-origin requests still carry the viewer's session (why the next post matters)" do
    # Sanitising stops script getting in through About me. But profiles still
    # share the app's origin, so the browser sends the viewer's session cookie on
    # same-origin requests. If any script ever did run here, it could act as the
    # viewer. Giving profiles their own origin is the structural fix, in the next
    # post. This uses the driver to make the request; nothing is injected.
    sign_in_through_the_browser(users(:one))
    visit public_profile_path("stebo")

    page.driver.browser.manage.timeouts.script_timeout = 5
    status, body = read_own_profile_from_the_page

    assert_equal 200, status, "the fetch ran as the signed-in viewer"
    assert_includes body, "about_me", "and returned the viewer's own profile data"
  end

  private
    def sign_in_through_the_browser(user)
      visit new_session_path
      fill_in "Email address", with: user.email_address
      fill_in "Password", with: "password"
      click_button "Sign in"
      assert_button "Sign out"
    end

    # A read-only, same-origin GET for the viewer's own profile, run from the
    # profile page. Deliberately not a write, and not against anyone else.
    def read_own_profile_from_the_page
      script = <<~JS
        var done = arguments[0];
        fetch('/profile/edit', { credentials: 'include' })
          .then(function (r) { return r.text().then(function (t) { done([r.status, t]); }); })
          .catch(function (e) { done([0, e.message]); });
      JS
      page.driver.browser.execute_async_script(script)
    end
end
