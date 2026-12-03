class PushSubscriptionsController < ApplicationController
  def create
    permitted = params.require(:subscription).permit(:endpoint, keys: %i[p256dh auth])
    saved = PushSubscriptions::Registrar.call(user: current_user, endpoint: permitted[:endpoint],
                                              keys: permitted[:keys] || {}, user_agent: request.user_agent)
    head(saved ? :created : :unprocessable_content)
  end

  def destroy
    current_user.push_subscriptions.where(endpoint: params[:endpoint]).destroy_all
    head :no_content
  end
end
