require "test_helper"

class NowPlayingTest < ActiveSupport::TestCase
  test "YouTube links become privacy-enhanced embeds" do
    %w[
      https://www.youtube.com/watch?v=dQw4w9WgXcQ
      https://youtube.com/watch?v=dQw4w9WgXcQ&t=42
      https://youtu.be/dQw4w9WgXcQ
      https://music.youtube.com/watch?v=dQw4w9WgXcQ
    ].each do |url|
      assert_equal "https://www.youtube-nocookie.com/embed/dQw4w9WgXcQ", NowPlaying.parse(url)&.embed_url, url
    end
  end

  test "Spotify tracks, albums and playlists become embeds" do
    assert_equal "https://open.spotify.com/embed/track/4cOdK2wGLETKBW3PvgPWqT",
      NowPlaying.parse("https://open.spotify.com/track/4cOdK2wGLETKBW3PvgPWqT?si=abc").embed_url
    assert_equal "https://open.spotify.com/embed/album/4cOdK2wGLETKBW3PvgPWqT",
      NowPlaying.parse("https://open.spotify.com/intl-de/album/4cOdK2wGLETKBW3PvgPWqT").embed_url
  end

  test "anything else is rejected" do
    [
      "https://youtube.com.evil.example/watch?v=dQw4w9WgXcQ", # a lookalike host
      "https://evil.example/?u=https://youtu.be/dQw4w9WgXcQ",  # a link inside a link
      "https://www.youtube.com/watch?v=not-an-id",             # the wrong shape of ID
      "https://open.spotify.com/track/4cOdK2wGLETKBW3PvgPWqT/extra",
      "https://open.spotify.com/artist/4cOdK2wGLETKBW3PvgPWqT", # not a kind we embed
      "javascript:alert(1)",
      "not a url at all"
    ].each { |url| assert_nil NowPlaying.parse(url), url }
  end
end
