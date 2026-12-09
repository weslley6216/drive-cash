module Vehicles
  module OdometerReadings
    class EventsController < ApplicationController
      def create
        Vehicles::OdometerReadingLog.client(attempt: params[:attempt], stage: params[:stage], detail: params[:detail])
        head :no_content
      end
    end
  end
end
