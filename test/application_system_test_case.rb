require "test_helper"
require_relative "support/capybara_chrome_cookies"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  # The app and the profiles live on different hosts (glitterbox.test and
  # <username>.glitterbox-profiles.test). Chrome's host resolver rules send them
  # all to the test server, wildcards included, so there's no DNS to set up.
  HOST_RULES = "MAP glitterbox.test %<server>s, MAP *.glitterbox-profiles.test %<server>s"

  # Google Chrome's password manager offers to save passwords after you sign in,
  # and warns about leaked ones ("password" is very leaked). Its pop-ups take
  # the browser's attention, so the next clicks on the page silently go nowhere.
  # Chromium doesn't have those Google features, which is why only CI failed.
  def self.quiet_chrome(options)
    options.add_preference("credentials_enable_service", false)
    options.add_preference("profile.password_manager_enabled", false)
    options.add_preference("profile.password_manager_leak_detection", false)
    options.add_argument("--disable-features=PasswordLeakDetection,PasswordCheck,PasswordManagerOnboarding")
  end

  if ENV["CAPYBARA_SERVER_PORT"]
    # Running in Docker: the browser lives in the selenium container, and
    # reaches the app at http://rails:45678 (see the alias in compose.yaml).
    served_by host: "rails", port: ENV["CAPYBARA_SERVER_PORT"]

    driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ], options: {
      browser: :remote,
      url: "http://#{ENV["SELENIUM_HOST"]}:4444"
    } do |options|
      options.add_argument("--host-resolver-rules=#{format(HOST_RULES, server: "rails")}")
      options.add_option("goog:loggingPrefs", { browser: "ALL" })
      quiet_chrome(options)
    end
  else
    driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ] do |options|
      options.add_argument("--host-resolver-rules=#{format(HOST_RULES, server: "127.0.0.1")}")
      options.add_option("goog:loggingPrefs", { browser: "ALL" })
      quiet_chrome(options)
    end
  end

  setup do
    Capybara.app_host = "http://glitterbox.test"
    Capybara.always_include_port = true
    # GitHub's runners are slower than a laptop, and saving the editor's form
    # (then reloading the page) can take more than Capybara's default 2 seconds.
    Capybara.default_max_wait_time = 5
    # Drain logs from earlier tests in this browser session so a failure dump
    # only shows what *this* test logged.
    page.driver.browser.logs.get(:browser)
  rescue StandardError
    # No browser yet (or the driver doesn't expose logs) — fine.
  end

  # When a browser test fails, print what the browser logged (JavaScript errors,
  # blocked requests). A failure screenshot shows *what* happened, this shows why.
  def after_teardown
    unless passed? || skipped?
      logs = page.driver.browser.logs.get(:browser).map { |entry| "  [#{entry.level}] #{entry.message}" }
      puts "\nBrowser console for #{name}:\n#{logs.presence&.join("\n") || "  (empty)"}"
    end
  rescue StandardError => error
    puts "(couldn't read the browser console: #{error.message})"
  ensure
    super
  end

  private
    def profile_page_url(username)
      "http://#{username}.glitterbox-profiles.test:#{Capybara.current_session.server.port}/"
    end

    # Opens the editor and waits until it has settled: the first preview has
    # loaded in its iframe. Typing any sooner can race the page starting up on a
    # slow CI runner, and the text gets lost.
    def visit_the_editor(display_name: "StEbO")
      visit edit_profile_path
      within_preview { assert_selector "h1", text: display_name }
    end

    # Looks inside the editor's preview. The preview reloads every time the form
    # changes, and if that happens mid-check, Selenium's view of the frame goes
    # stale. So keep trying (including the assertions) until it settles. Each try
    # only waits briefly: one long wait could be spent looking at the old page.
    PREVIEW_RELOAD_ERRORS = [
      Capybara::ExpectationNotMet,
      Selenium::WebDriver::Error::UnknownError,
      Selenium::WebDriver::Error::StaleElementReferenceError,
      Selenium::WebDriver::Error::NoSuchFrameError
    ].freeze

    def within_preview(timeout: Capybara.default_max_wait_time, &block)
      deadline = Time.now + timeout
      begin
        using_wait_time(0.5) { within_frame("preview", &block) }
      rescue *PREVIEW_RELOAD_ERRORS
        raise if Time.now > deadline
        sleep 0.1
        retry
      end
    end

    # Clicks can be no-ops on CI: Inertia buttons before Vue hydrates, and
    # sometimes plain cross-host links under Chrome's host-resolver rules.
    # Keep trying the click (the block) until the expected page text appears.
    # The wait is always page-scoped — don't wrap this in `within`.
    def click_until(wait_for:, timeout: Capybara.default_max_wait_time, &click)
      deadline = Time.now + timeout
      begin
        click.call
        assert_text wait_for, wait: 1
      rescue Minitest::Assertion, Capybara::ElementNotFound
        raise if Time.now > deadline
        retry
      end
    end

    def sign_in_through_the_browser(user, password: "password")
      visit new_session_path
      fill_in "Email address", with: user.email_address
      fill_in "Password", with: password
      click_button "Sign in"
      assert_button "Sign out"
    end
end
