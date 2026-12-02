module Maintenances
  module Suggestions
    Suggestion = Data.define(:key, :kind, :interval_km) do
      def name
        I18n.t("maintenances.suggestions.#{key}")
      end
    end

    ENTRIES = [
      Suggestion.new(key: 'oil_change', kind: 'engine', interval_km: 5_000),
      Suggestion.new(key: 'air_filter', kind: 'filters', interval_km: 10_000),
      Suggestion.new(key: 'oil_filter', kind: 'filters', interval_km: 10_000),
      Suggestion.new(key: 'tire_rotation', kind: 'tires', interval_km: 10_000),
      Suggestion.new(key: 'tire_change', kind: 'tires', interval_km: 50_000),
      Suggestion.new(key: 'brake_pads', kind: 'brakes', interval_km: 30_000),
      Suggestion.new(key: 'spark_plugs', kind: 'electrical', interval_km: 40_000),
      Suggestion.new(key: 'timing_belt', kind: 'engine', interval_km: 60_000)
    ].freeze

    def self.all
      ENTRIES
    end
  end
end
