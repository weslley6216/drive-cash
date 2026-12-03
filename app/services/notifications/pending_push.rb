module Notifications
  class PendingPush
    WINDOW = 24.hours

    def initialize(user:)
      @user = user
    end

    def call
      pending.order(created_at: :asc).each { |notification| PushDelivery.call(notification) }
    end

    private

    def pending
      @user.notifications.visible.unread.unpushed.created_since(WINDOW.ago)
        .where(kind: Registry::PUSH_KINDS)
        .where.not(kind: @user.notification_settings.disabled_kinds)
    end
  end
end
