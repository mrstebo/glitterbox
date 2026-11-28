require "test_helper"

class AboutMeSanitizerTest < ActiveSupport::TestCase
  test "plain formatting is kept" do
    html = AboutMeSanitizer.call("I like <b>loud music</b> and <a href=\"https://example.com\">websites</a>.<ul><li>one</li></ul>")

    assert_includes html, "<b>loud music</b>"
    assert_includes html, "<li>one</li>"
  end

  # The same inputs that got past the blocklist, now made safe.
  test "script tags are removed" do
    assert_not_includes AboutMeSanitizer.call("<script>bad()</script>"), "script"
    assert_not_includes AboutMeSanitizer.call("<scr<script>ipt>bad()</scr</script>ipt>"), "<script"
  end

  test "event handlers are removed, however they're written" do
    [ "<img src=x onerror=MARKER>", "<img src=x /onerror=MARKER>", "<svg/onload=MARKER>" ].each do |payload|
      html = AboutMeSanitizer.call(payload)
      assert_not_includes html, "onerror"
      assert_not_includes html, "onload"
    end
  end

  test "links and images can only point somewhere safe" do
    assert_not_includes AboutMeSanitizer.call(%q{<a href="javascript:evil()">x</a>}), "javascript"
    assert_not_includes AboutMeSanitizer.call(%q(<img src="http://tracker.example/pixel.gif">)), "tracker"
  end

  test "untrusted links get rel and open in a new tab" do
    html = AboutMeSanitizer.call(%q(<a href="https://example.com">x</a>))

    assert_includes html, %(rel="nofollow ugc noopener")
    assert_includes html, %(target="_blank")
  end
end
