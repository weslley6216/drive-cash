module Notifications
  class QuietHours
    START_HOUR = 22
    END_HOUR = 6

    def self.quiet?(time = Time.current)
      hour = time.in_time_zone.hour
      hour >= START_HOUR || hour < END_HOUR
    end
  end
end
