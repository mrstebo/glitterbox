require "application_system_test_case"

# Throwaway: repeat the confirm flow and show what the server saw when it fails.
class ClickDebugTest < ApplicationSystemTestCase
  10.times do |n|
    test "confirm flow #{n}" do
      log = Rails.root.join("log/test.log")
      start = log.size
      sign_in_through_the_browser(users(:one))
      visit profile_page_url("tom")
      click_link "+ Add Tom as a friend"
      assert_selector "h1", text: "Add Tom as a friend?"
      button = find_button("Send friend request")
      puts "\n[#{n}] button rect=#{evaluate_script("JSON.stringify(document.querySelector('button[type=submit]').getBoundingClientRect())")} at-center=#{evaluate_script("(()=>{const r=document.querySelector('button[type=submit]').getBoundingClientRect();const e=document.elementFromPoint(r.x+r.width/2,r.y+r.height/2);return e&&e.outerHTML.slice(0,80)})()")} scroll=#{evaluate_script("[document.documentElement.scrollWidth, document.documentElement.clientWidth, window.scrollY].join(',')")}"
      button.click
      begin
        assert_text "Friend request sent to Tom."
      rescue Minitest::Assertion
        puts "[#{n}] FAILED. Server saw:\n" + File.read(log).byteslice(start..).lines.grep(/Started|Completed|Error|Can't verify|Redirected/).last(25).join
        puts "[#{n}] url=#{current_url} body=#{page.text[0, 200].inspect}"
        raise
      end
    end
  end
end
