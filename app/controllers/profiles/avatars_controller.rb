# Uploading and removing your profile picture (on the app, as you).
class Profiles::AvatarsController < InertiaController
  def create
    profile = Current.user.profile
    # New pictures wait to be checked before anyone else sees them.
    if profile.update(pending_avatar: params.require(:avatar))
      PictureCheckJob.perform_later(profile.id, profile.pending_avatar.blob.id)
      redirect_to edit_profile_path, notice: "Thanks! We're checking your new picture. It'll show on your profile in a moment."
    else
      redirect_to edit_profile_path, inertia: { errors: { avatar: profile.errors[:avatar] } }
    end
  end

  def destroy
    profile = Current.user.profile
    profile.avatar.purge
    profile.pending_avatar.purge
    redirect_to edit_profile_path, notice: "Profile picture removed."
  end
end
