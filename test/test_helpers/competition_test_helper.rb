module CompetitionTestHelper
  # A competition in the phase given, with dates around now.
  def make_competition(phase = :entries, theme: "halloween", title: "Spooky Season")
    dates = {
      upcoming: [ 1.day.from_now, 2.days.from_now, 3.days.from_now ],
      entries: [ 1.day.ago, 1.day.from_now, 2.days.from_now ],
      voting: [ 2.days.ago, 1.day.ago, 1.day.from_now ],
      counting: [ 3.days.ago, 2.days.ago, 1.hour.ago ]
    }.fetch(phase)
    Competition.create!(title:, theme:, entries_open_at: dates[0], voting_opens_at: dates[1], voting_closes_at: dates[2])
  end

  # Somebody who's been around a while, signing in from their own place.
  def competitor(name, joined: 1.year.ago, ip: nil)
    @competitors = (@competitors || 0) + 1
    user = User.create!(email_address: "#{name}@example.com", password: "password", created_at: joined)
    user.sessions.create!(ip_address: ip || "192.0.2.#{@competitors}")
    user.create_profile!(username: name, display_name: name.capitalize).tap { TextCheckJob.perform_now(it.id) }
  end
end
