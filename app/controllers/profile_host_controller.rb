# The base for everything served on a profile host (stebo.glitterbox-profiles…).
#
# Profile hosts have no forms, no sessions and nothing to change, so they don't
# need forgery protection, and they should never set a cookie. Turning forgery
# protection off entirely (not just skipping the check) matters: inertia_rails
# sets an XSRF-TOKEN cookie on every HTML response from any controller whenever
# it's on, and generating that token also starts a session.
class ProfileHostController < ApplicationController
  allow_unauthenticated_access
  skip_forgery_protection

  private
    def protect_against_forgery? = false
end
