class ProfilesController < ApplicationController
  def edit
    saved = flash[:profile_saved].present?
    flash.delete(:profile_saved)

    render Profiles::EditView.new(user: current_user, reauthenticated: reauthenticated?, unread_count: current_user.unread_notifications_count, saved: saved)
  end

  def update
    current_user.assign_attributes(profile_params)

    return redirect_to new_reauthentication_path if current_user.changing_credentials? && !reauthenticated?

    if current_user.save
      current_user.revoke_sessions_except(Current.session) if current_user.saved_change_to_password_digest?
      redirect_to edit_profile_path, flash: { profile_saved: current_user.saved_changes? }
    else
      render Profiles::EditView.new(user: current_user, reauthenticated: reauthenticated?, unread_count: current_user.unread_notifications_count), status: :unprocessable_content
    end
  end

  private

  def profile_params
    fields = current_user.provider.present? ? %i[name phone] : %i[name email_address phone password password_confirmation]
    params.require(:user).permit(*fields)
  end
end
