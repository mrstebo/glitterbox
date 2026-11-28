# Capybara 3.40 clears cookies between tests by calling the Chrome DevTools
# command Storage.clearDataForOrigin with an origin of "*". Chrome 158 rejects
# that ("* is not a valid URL"), so clear the cookies another way.
# Remove this once a newer Capybara fixes it.
module CapybaraChromeCookies
  private
    def execute_cdp(cmd, params = {})
      if cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"
        super("Network.clearBrowserCookies")
      else
        super
      end
    end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraChromeCookies)
