require "application_system_test_case"

# Throwaway: repeat the confirm flow and show what the server saw when it fails.
class ClickDebugTest < ApplicationSystemTestCase
  PROBE = <<~JS
    (function(selector, text) {
      const el = [...document.querySelectorAll(selector)].find(e => e.textContent.includes(text));
      if (!el) return 'not found';
      const r = el.getBoundingClientRect();
      const hit = document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2);
      return JSON.stringify({ x: r.x, y: r.y, w: r.width, h: r.height, hit: hit && hit.outerHTML.slice(0, 80),
        sw: document.documentElement.scrollWidth, cw: document.documentElement.clientWidth, sy: window.scrollY,
        ready: document.readyState });
    })
  JS

  def probe(selector, text) = evaluate_script("#{PROBE}(#{selector.to_json}, #{text.to_json})")

  def server_log(start)
    File.read(Rails.root.join("log/test.log")).byteslice(start..).lines.grep(/Started|Completed|Error|Can't verify|Redirected/).last(25).join
  end

  10.times do |n|
    test "confirm flow #{n}" do
      start = Rails.root.join("log/test.log").size
      t = Time.now
      sign_in_through_the_browser(users(:one))
      puts "\n[#{n}] signed in after #{(Time.now - t).round(2)}s"
      visit profile_page_url("tom")
      puts "\n[#{n}] link: #{probe("a", "Add Tom")}"
      clicked = Time.now
      click_link "+ Add Tom as a friend"
      begin
        assert_selector "h1", text: "Add Tom as a friend?", wait: 30
        puts "[#{n}] confirm page after #{(Time.now - clicked).round(2)}s"
      rescue Minitest::Assertion
        puts "[#{n}] LINK FAILED url=#{current_url}\n#{server_log(start)}"
        raise
      end
      puts "[#{n}] button: #{probe("button", "Send friend request")}"
      clicked = Time.now
      click_button "Send friend request"
      begin
        assert_text "Friend request sent to Tom.", wait: 30
        puts "[#{n}] sent after #{(Time.now - clicked).round(2)}s"
      rescue Minitest::Assertion
        puts "[#{n}] BUTTON FAILED url=#{current_url}\n#{server_log(start)}"
        raise
      end
    end
  end
end
