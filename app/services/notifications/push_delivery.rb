module Notifications
  class PushDelivery
    TTL = 12.hours.to_i

    def self.call(notification, badge_count:)
      return unless Vapid.configured?

      payload = PushPayload.call(notification, badge_count:).to_json
      notification.user.push_subscriptions.each { |subscription| deliver(notification, subscription, payload) }
      notification.mark_pushed!
    end

    def self.deliver(notification, subscription, payload)
      WebPush.payload_send(message: payload, endpoint: subscription.endpoint, p256dh: subscription.p256dh,
                           auth: subscription.auth, vapid: Vapid.keys, ttl: TTL, urgency: 'normal')
      Rails.logger.info "[Push] notification #{notification.id} (#{notification.kind}) sent to subscription #{subscription.id}"
    rescue WebPush::ExpiredSubscription, WebPush::InvalidSubscription
      subscription.destroy
    rescue WebPush::ResponseError => e
      Rails.logger.error "[Push] subscription #{subscription.id}: #{e.message}"
    end
    private_class_method :deliver
  end
end
