# frozen_string_literal: true

# The base for every page rendered with Inertia (the app itself, not public profiles).
class InertiaController < ApplicationController
  # Inertia sends JSON, and we read the params at the top level, so there's
  # no need for Rails to also wrap them in a key named after the controller.
  wrap_parameters false

  # Shared with every page, as usePage().props.current_user.
  inertia_share current_user: -> {
    user = resume_session&.user
    user && { email_address: user.email_address, username: user.profile&.username }
  }
end
