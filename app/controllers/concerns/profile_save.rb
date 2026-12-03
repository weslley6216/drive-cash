module ProfileSave
  extend ActiveSupport::Concern

  private

  def profile_params
    fields = current_user.provider.present? ? %i[name phone avatar remove_avatar] : %i[name email_address phone password password_confirmation avatar remove_avatar]
    params.require(:user).permit(*fields)
  end

  def redirect_to_saved_profile
    redirect_to edit_profile_path, flash: { profile_saved: current_user.saved_profile_changes?, pill: (t('profiles.update.photo_removed') if current_user.saved_avatar_removal?) }.compact
  end
end
