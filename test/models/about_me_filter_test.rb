require "test_helper"

# These tests document that the blocklist filter is bypassable: each one gets a
# dangerous attribute or tag past it. The payloads are benign markers; the point
# is only to prove the filter missed them. AboutMeSanitizer (allowlist) replaces
# this, and its tests show the same inputs made safe.
class AboutMeFilterTest < ActiveSupport::TestCase
  test "it does stop the obvious things" do
    assert_equal "", AboutMeFilter.call("<script>bad()</script>")
    assert_not_includes AboutMeFilter.call(%q{<img src=x onerror="bad()">}), "onerror"
  end

  # Each of these is a known XSS filter bypass. A passing test here is bad news:
  # it means the filter let something through.
  test "a slash instead of a space keeps the handler" do
    assert_includes AboutMeFilter.call("<img src=x/onerror=MARKER>"), "onerror"
  end

  test "nested tags reassemble after one pass" do
    assert_includes AboutMeFilter.call("<scr<script>ipt>MARKER</scr</script>ipt>"), "<script>"
  end

  test "it only looks at the literal text, so it misses other tags" do
    assert_includes AboutMeFilter.call("<svg/onload=MARKER>"), "onload"
  end
end
