module Vehicles
  module OdometerReadingLog
    TAG = '[OdometerPhoto]'.freeze
    MAX_FIELD_LENGTH = 200
    UNSAFE_CHARACTERS = %r{[^\w .:=/+-]}

    def self.client(attempt:, stage:, detail:)
      write("client attempt=#{clean(attempt)} stage=#{clean(stage)} #{clean(detail)}".strip)
    end

    def self.server(event, **fields)
      write([event, *fields.map { |key, value| "#{key}=#{clean(value)}" }].join(' '))
    end

    def self.clean(value) = value.to_s.gsub(UNSAFE_CHARACTERS, '?').first(MAX_FIELD_LENGTH)

    def self.write(line) = Rails.logger.info("#{TAG} #{line}")

    private_class_method :clean, :write
  end
end
