# GET /avatars/:username on a profile host: someone's profile picture, as the
# re-encoded 400×400 WebP (never the original upload).
class AvatarsController < ProfileHostController
  def show
    profile = Profile.find_by!(username: params[:username].to_s.downcase)
    raise ActiveRecord::RecordNotFound unless profile.avatar.attached?

    picture = profile.avatar.variant(:square).processed
    # The URL includes ?v=<blob id>, so a new picture gets a new URL and this can be cached for a long time.
    expires_in 1.year, public: true
    send_data picture.download, type: "image/webp", disposition: "inline"
  end
end
