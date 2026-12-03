module Profiles
  class AvatarsController < ApplicationController
    def update
      if current_user.update(params.require(:user).permit(:avatar))
        redirect_to edit_profile_path
      else
        redirect_to edit_profile_path, alert: current_user.errors.full_messages.to_sentence
      end
    end

    def destroy
      current_user.avatar.purge_later
      redirect_to edit_profile_path, flash: { pill: t('.removed') }
    end
  end
end
