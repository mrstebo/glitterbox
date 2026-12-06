# The moment sign-ups open (see Signups). An ISO 8601 time, e.g.
# 2027-03-01T00:00:00Z. Left unset, sign-ups are open.
Rails.application.config.x.signups_open_at = ENV["SIGNUPS_OPEN_AT"].presence&.then { Time.iso8601(it) }
