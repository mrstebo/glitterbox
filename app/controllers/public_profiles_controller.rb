# Public profiles are plain Rails pages, not Inertia ones. Later in the series
# they move to their own origin, away from the app's cookies and scripts.
class PublicProfilesController < ApplicationController
  allow_unauthenticated_access
  layout "profile"

  def show
    @profile = Profile.find_by!(username: params[:username].to_s.downcase)
  end
end
