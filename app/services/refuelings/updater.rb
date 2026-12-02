module Refuelings
  class Updater
    include SyncsOdometer

    def self.call(refueling:, params:)
      new(refueling: refueling, params: params).call
    end

    def initialize(refueling:, params:)
      @refueling = refueling
      @params = params
    end

    def call
      previous_km = @refueling.vehicle.odometer_km

      result = nil

      Refueling.transaction do
        if @refueling.update(@params) && sync_expense
          sync_odometer(@refueling)
          result = Result.new(success?: true, refueling: @refueling, odometer_advanced: odometer_advanced?(@refueling, previous_km))
        else
          result = Result.new(success?: false, refueling: @refueling, odometer_advanced: false)
          raise ActiveRecord::Rollback
        end
      end

      result
    end

    private

    def sync_expense
      return true unless @refueling.expense

      @refueling.expense.update(amount: @refueling.total_amount, date: @refueling.date, vendor: @refueling.vendor)
    end
  end
end
