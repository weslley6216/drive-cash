module Vehicles
  class OdometerReader
    PROMPT_PATH = Rails.root.join('app', 'services', 'ai', 'prompts', 'odometer_reading.txt').freeze

    def self.call(photo:) = new(photo: photo).call

    def initialize(photo:)
      @photo = photo
    end

    def call
      image = OdometerPhoto.parse(@photo)
      return nil unless image

      answer = Llm::Client.read_image(image: image, prompt: File.read(PROMPT_PATH))
      km = answer['odometer_km'] if answer.is_a?(Hash)
      km.is_a?(Integer) && km >= 0 ? km : nil
    rescue Llm::Error
      nil
    end
  end
end
