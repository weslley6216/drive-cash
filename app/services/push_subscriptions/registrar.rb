module PushSubscriptions
  class Registrar
    def self.call(user:, endpoint:, keys:, user_agent:)
      keys = keys.to_h.with_indifferent_access
      subscription = PushSubscription.find_or_initialize_by(endpoint: endpoint)
      subscription.assign_attributes(user: user, p256dh: keys[:p256dh], auth: keys[:auth], user_agent: user_agent)
      subscription.save
    end
  end
end
