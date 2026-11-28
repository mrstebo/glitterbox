# ⚠️  DELIBERATELY UNSAFE. This is the *wrong* way to allow HTML, kept to show
# why in the blog post "We Forgot to Block Something". It is a blocklist: it
# tries to strip the bad things and keep everything else. Blocklists lose,
# because you have to think of every trick an attacker might use, and they only
# have to find one you missed. The allowlist version (AboutMeSanitizer) replaces
# this. Do not use this in anything real.
class AboutMeFilter
  def self.call(html)
    return "" if html.blank?

    html
      .gsub(%r{<script.*?>.*?</script>}mi, "") # no <script> tags
      .gsub(/javascript:/i, "")                # no javascript: urls
      .gsub(/\son\w+\s*=\s*("[^"]*"|'[^']*'|\S+)/i, "") # no onclick=, onerror= …
  end
end
