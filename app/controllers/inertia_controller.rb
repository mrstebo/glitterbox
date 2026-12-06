# frozen_string_literal: true

# The base for every page rendered with Inertia (the app itself, not public profiles).
class InertiaController < ApplicationController
  # Inertia sends JSON, and we read the params at the top level, so there's
  # no need for Rails to also wrap them in a key named after the controller.
  wrap_parameters false

  # Shared with every page, as usePage().props.
  inertia_share current_user: -> {
    user = resume_session&.user
    user && {
      email_address: user.email_address,
      username: user.profile&.username,
      profile_url: user.profile && ProfileHost.url(user.profile.username, request)
    }
  }

  # For the "Friends (2)" link in the nav.
  inertia_share friend_requests_count: -> { resume_session&.user&.profile&.incoming_friend_requests&.count.to_i }

  # For moderators: how many cases are waiting (nil for everyone else, so no link).
  inertia_share moderation_waiting: -> {
    ModerationCase.waiting.count if resume_session&.user&.moderator?
  }

  # Whether people can sign up yet (see Signups), for the header and home page.
  inertia_share signups: -> { { open: Signups.open?, opens_at: Signups.opens_at&.iso8601, opening_day: Signups.opening_day } }

  # e.g. "glitterbox-profiles.localhost:3000", for showing people their page's address.
  inertia_share profile_domain: -> { ProfileHost.url("", request).delete_prefix(request.protocol).delete_prefix(".").delete_suffix("/") }
end
