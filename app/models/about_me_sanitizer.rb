# Cleans the HTML people write in their About me, the right way: an allowlist.
# We say exactly which tags and attributes are allowed, and Sanitize (built on
# Nokogiri's HTML5 parser) drops everything else. We don't try to spot the bad
# things; we keep only the things we understand, so a trick we didn't think of
# has nothing to land on.
class AboutMeSanitizer
  CONFIG = Sanitize::Config.freeze_config(
    elements: %w[p br b strong i em u a ul ol li blockquote h2 h3 img],
    attributes: {
      "a" => %w[href title],
      "img" => %w[src alt]
    },
    # Links and images can only point somewhere over https (or an email link).
    protocols: {
      "a" => { "href" => %w[https mailto] },
      "img" => { "src" => %w[https] }
    },
    # User links are untrusted, so tell search engines and open them safely.
    add_attributes: {
      "a" => { "rel" => "nofollow ugc noopener", "target" => "_blank" }
    }
  )

  def self.call(html)
    return "" if html.blank?

    Sanitize.fragment(html, CONFIG)
  end
end
