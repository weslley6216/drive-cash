module Notifications
  class Vapid
    def self.keys
      {
        subject:     ENV.fetch('VAPID_SUBJECT', nil),
        public_key:  ENV.fetch('VAPID_PUBLIC_KEY', nil),
        private_key: ENV.fetch('VAPID_PRIVATE_KEY', nil)
      }
    end

    def self.configured? = keys.values.all?(&:present?)
  end
end
