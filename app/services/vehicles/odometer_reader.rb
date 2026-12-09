module Vehicles
  class OdometerReader
    PROMPT_PATH = Rails.root.join('app', 'services', 'ai', 'prompts', 'odometer_reading.txt').freeze

    def self.call(photo:) = new(photo: photo).call

    def initialize(photo:)
      @photo = photo
    end

    def call
      image = OdometerPhoto.parse(@photo)
      return unreadable_photo unless image

      OdometerReadingLog.server('photo_received', mime: image.mime_type, chars: @photo.length)
      started_at = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      km = read_km(image)
      OdometerReadingLog.server('model_answered', km: km.inspect, ms: elapsed_ms(started_at))
      km
    rescue Llm::Error => error
      OdometerReadingLog.server('model_failed', error: error.class.name)
      nil
    end

    private

    def read_km(image)
      answer = Llm::Client.read_image(image: image, prompt: File.read(PROMPT_PATH))
      km = answer['odometer_km'] if answer.is_a?(Hash)
      km.is_a?(Integer) && km >= 0 ? km : nil
    end

    def unreadable_photo
      OdometerReadingLog.server('photo_rejected', chars: @photo.to_s.length)
      nil
    end

    def elapsed_ms(started_at) = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - started_at) * 1000).round
  end
end
