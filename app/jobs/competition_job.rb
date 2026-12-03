# Finishes competitions once voting has closed: counts the votes, hands out
# the places (see Competition#count!), and forgets where votes came from once
# they're too old to help spot sock puppets. Runs every 5 minutes.
class CompetitionJob < ApplicationJob
  queue_as :default

  def perform
    Competition.to_count.find_each(&:count!)

    old = Competition.finished.where(finished_at: ...VoteRules::WINDOW.ago).select(:id)
    CompetitionVote.where(competition_id: old).where.not(ip_address: nil).update_all(ip_address: nil)
  end
end
