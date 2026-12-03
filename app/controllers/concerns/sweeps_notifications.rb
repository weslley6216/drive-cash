module SweepsNotifications
  extend ActiveSupport::Concern

  class_methods do
    def sweeps_notifications(only: %i[create update])
      after_action :enqueue_notifications_event, only: only, if: -> { response.successful? || response.redirect? }
    end
  end

  private

  def enqueue_notifications_event
    NotificationsEventJob.perform_later(current_user.id)
  end
end
