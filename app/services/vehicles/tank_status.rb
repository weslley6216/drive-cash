module Vehicles
  class TankStatus
    LOW_RATIO = 0.25

    def self.for(balance, full)
      return :negative if balance.negative?
      return :empty if balance.zero?

      ratio = full.to_f.positive? ? balance.to_f / full.to_f : 0
      ratio <= LOW_RATIO ? :low : :ok
    end
  end
end
