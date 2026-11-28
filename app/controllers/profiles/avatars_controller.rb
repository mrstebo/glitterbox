# Uploading and removing your profile picture (on the app, as you).
class Profiles::AvatarsController < InertiaController
  def create
    profile = Current.user.profile
    if profile.update(avatar: params.require(:avatar))
      redirect_to edit_profile_path, notice: "Profile picture updated."
    else
      redirect_to edit_profile_path, inertia: { errors: { avatar: profile.errors[:avatar] } }
    end
  end

  def destroy
    Current.user.profile.avatar.purge
    redirect_to edit_profile_path, notice: "Profile picture removed."
  end
end
