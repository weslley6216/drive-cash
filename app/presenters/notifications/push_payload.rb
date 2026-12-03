module Notifications
  class PushPayload
    include Rails.application.routes.url_helpers

    def self.call(notification, badge_count:) = new(notification, badge_count:).call

    def initialize(notification, badge_count:)
      @notification = notification
      @badge_count = badge_count
      @row = Presenters.present(notification)
    end

    def call
      {
        title:       @row.title,
        body:        @row.body,
        url:         open_notification_path(@notification),
        tag:         "notification-#{@notification.id}",
        badge_count: @badge_count,
        actions:     actions
      }
    end

    private

    def actions
      return [] unless @row.inline_action

      [{ action: 'inline', title: @row.inline_action.label, url: open_notification_path(@notification, via: 'inline') }]
    end
  end
end
