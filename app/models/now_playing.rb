# The song (or album, or playlist) on someone's profile.
#
# People paste an ordinary YouTube or Spotify link, and we only accept the
# shapes we recognise. We then build the embed URL ourselves, so nothing from
# the pasted link reaches the page except an ID that has matched a strict pattern.
class NowPlaying
  YOUTUBE_ID = /\A[A-Za-z0-9_-]{11}\z/
  SPOTIFY_ID = /\A[A-Za-z0-9]{22}\z/
  SPOTIFY_KINDS = %w[track album playlist].freeze
  YOUTUBE_HOSTS = %w[youtube.com www.youtube.com m.youtube.com music.youtube.com].freeze

  # Where embedded players can come from. The profile's Content Security Policy uses this too.
  EMBED_ORIGINS = %w[https://www.youtube-nocookie.com https://open.spotify.com].freeze

  attr_reader :service, :embed_url, :link

  def self.parse(url)
    uri = URI.parse(url.to_s.strip)
    return unless %w[http https].include?(uri.scheme)

    case uri.host.to_s.downcase
    when *YOUTUBE_HOSTS
      youtube(URI.decode_www_form(uri.query.to_s).to_h["v"]) if uri.path == "/watch"
    when "youtu.be"
      youtube(uri.path.delete_prefix("/"))
    when "open.spotify.com"
      # Links shared from some countries start with a language, like /intl-de/track/…
      parts = uri.path.delete_prefix("/").split("/").reject { |part| part.start_with?("intl-") }
      spotify(*parts)
    end
  rescue URI::InvalidURIError
    nil
  end

  def self.youtube(id)
    return unless id.to_s.match?(YOUTUBE_ID)

    new("YouTube", "https://www.youtube-nocookie.com/embed/#{id}", "https://www.youtube.com/watch?v=#{id}")
  end

  def self.spotify(kind = nil, id = nil, *rest)
    return unless rest.empty? && SPOTIFY_KINDS.include?(kind) && id.to_s.match?(SPOTIFY_ID)

    new("Spotify", "https://open.spotify.com/embed/#{kind}/#{id}", "https://open.spotify.com/#{kind}/#{id}")
  end

  private_class_method :new, :youtube, :spotify

  def initialize(service, embed_url, link)
    @service = service
    @embed_url = embed_url
    @link = link
  end
end
