# An entry in a competition, on its entrant's own profile host
# (kit.glitterbox-profiles…/entries/spooky-season): the profile as it looked
# when they entered, drawn by the same page as the real thing, under the same
# Content Security Policy. Nothing here comes from their live profile.
class CompetitionEntriesController < PublicProfilesController
  before_action :find_entry

  def show
    @profile = @entry.as_profile
    @competition = @entry.competition
    render "public_profiles/show"
  end

  # The entry's own copy of the profile picture.
  def picture
    picture = @entry.picture.attached? ? @entry.picture : raise(ActiveRecord::RecordNotFound)
    expires_in 1.year, public: true
    send_data picture.download, type: "image/webp", disposition: "inline"
  end

  private
    # Entries disappear if they're disqualified, or the entrant is suspended.
    def find_entry
      owner = Profile.find_by!(username: ProfileHost.subdomain(request))
      raise ActiveRecord::RecordNotFound if owner.suspended?

      @entry = owner.competition_entries.standing.joins(:competition).find_by!(competitions: { slug: params[:slug] })
    end
end
