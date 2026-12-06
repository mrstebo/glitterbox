# Counts profile views, once per visitor per day, without cookies (profile
# hosts never set one) and without storing anyone's IP address.
#
# To tell visitors apart for a day, we keep a fingerprint in the cache: an
# HMAC of their IP, the profile and the date, with a key only the app knows.
# It can't be turned back into the IP, and it's forgotten after a day.
module ProfileViews
  # Link checkers, search engines and the like. Not perfect, and it doesn't
  # need to be: it's a bit of fun on your home page, not analytics.
  BOT = /bot|crawl|spider|slurp|preview|fetch|curl|wget|python|ruby|http|monitor|health/i

  module_function

  def count!(profile, request, today: Date.current)
    return if request.user_agent.blank? || request.user_agent.match?(BOT)

    fingerprint = OpenSSL::HMAC.hexdigest("SHA256", secret, [ request.remote_ip, profile.id, today ].join("|"))
    # write unless_exist returns false when the key was already there.
    return unless Rails.cache.write("profile-view:#{fingerprint}", true, expires_in: 1.day, unless_exist: true)

    Profile.update_counters(profile.id, views_count: 1)
  end

  def secret = Rails.application.key_generator.generate_key("profile-views", 32)
end
