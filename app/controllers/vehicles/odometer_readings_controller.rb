module Vehicles
  class OdometerReadingsController < ApplicationController
    include RequiresVehicle

    def create
      render Vehicles::OdometerReadingView.new(vehicle: current_user.vehicle, attempted: true,
                                               reading_km: Vehicles::OdometerReader.call(photo: params.require(:photo)))
    end
  end
end
