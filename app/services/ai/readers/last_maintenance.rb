module Ai
  module Readers
    class LastMaintenance
      def initialize(params, user:)
        @params = params
        @user = user
      end

      def call
        vehicle = @user.vehicle
        return nil unless vehicle

        name = @params['name'].presence
        scope = vehicle.maintenances
        scope = scope.named(name) if name
        scope.order(:last_done_km).last
      end
    end
  end
end
