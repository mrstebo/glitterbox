# POST / on preview.glitterbox-profiles…: renders the real profile page from the
# editor's unsaved form, inside a sandboxed iframe in the editor. Nothing is saved,
# and the request carries no cookies (it's a different host to the app), so
# there's nothing for a forged request to do. (Forgery protection is skipped in
# PublicProfilesController.)
class ProfilePreviewsController < PublicProfilesController
  before_action :only_inside_the_editor

  # Same policy as a profile, except the editor may put it in an iframe.
  content_security_policy do |policy|
    policy.frame_ancestors -> { "#{request.protocol}#{Rails.configuration.x.app_host}:*" }
  end

  def create
    @profile = Profile.new(params.permit(:username, :display_name, :about_me, *Profile.widget_params, theme: ProfileTheme.attribute_names))
    @profile.display_name = @profile.username if @profile.display_name.blank?
    @preview = true
    render "public_profiles/show"
  end

  private
    # Browsers say where a request's response is going in Sec-Fetch-Dest. A preview
    # is only ever shown in the editor's iframe, so a top-level visit (say, a form
    # on another site posting here) gets nothing. Browsers only send the header to
    # secure origins (https, or localhost), so if it's missing we can't tell, and
    # let the request through: the frame-ancestors policy still applies.
    def only_inside_the_editor
      destination = request.headers["Sec-Fetch-Dest"]
      head :forbidden if destination.present? && destination != "iframe"
    end
end
