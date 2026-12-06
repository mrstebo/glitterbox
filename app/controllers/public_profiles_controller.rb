# Public profiles: plain Rails pages on their own host (stebo.glitterbox-profiles…),
# with no app cookies and no JavaScript.
class PublicProfilesController < ProfileHostController
  layout "profile"

  # Profiles only run the platform's own widget script, from their own host, and
  # never anything inline. So even if something got past AboutMeSanitizer, the
  # browser would refuse to run it. The only frames allowed are the music players.
  content_security_policy do |policy|
    policy.default_src :none
    policy.script_src :self
    policy.style_src :self
    policy.img_src :self, :https
    policy.connect_src
    policy.font_src
    policy.frame_src(*NowPlaying::EMBED_ORIGINS)
    policy.form_action :none
    policy.base_uri :none
    policy.object_src :none
    policy.frame_ancestors :none
  end

  def show
    @profile = Profile.find_by!(username: ProfileHost.subdomain(request))
    return render(:suspended) if @profile.suspended?

    ProfileViews.count!(@profile, request)
  end
end
