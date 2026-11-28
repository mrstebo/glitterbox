# Public profiles: plain Rails pages on their own host (stebo.glitterbox-profiles…),
# with no app cookies and no JavaScript.
class PublicProfilesController < ProfileHostController
  layout "profile"

  # Profiles run no scripts at all, so the policy can say so. Even if something
  # ever got past AboutMeSanitizer, the browser would refuse to run it.
  content_security_policy do |policy|
    policy.default_src :none
    policy.script_src :none
    policy.style_src :self
    policy.img_src :https
    policy.connect_src
    policy.font_src
    policy.frame_src
    policy.form_action :none
    policy.base_uri :none
    policy.object_src :none
    policy.frame_ancestors :none
  end

  def show
    @profile = Profile.find_by!(username: ProfileHost.subdomain(request))
  end
end
