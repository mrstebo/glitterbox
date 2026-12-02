# Brings upvote scores up to date (see Ranking): one profile's, just after it's
# been upvoted, or everyone's, every 15 minutes, as old votes fade.
class RankingJob < ApplicationJob
  queue_as :default

  def perform(profile_id = nil)
    if profile_id
      profile = Profile.find_by(id: profile_id) and Ranking.refresh_profile!(profile)
    else
      Ranking.refresh!
    end
  end
end
