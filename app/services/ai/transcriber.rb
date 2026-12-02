module Ai
  class Transcriber
    MAX_RECORDING_SECONDS = 60
    MAX_AUDIO_BYTES = 5.megabytes

    Result = Data.define(:text, :error) do
      def success? = error.nil?
    end

    def self.call(audio)
      return Result.new(text: nil, error: :silence) unless recording?(audio)
      return Result.new(text: nil, error: :failed) if audio.size > MAX_AUDIO_BYTES

      text = Llm::Client.transcribe(audio: audio).to_s.strip
      return Result.new(text: nil, error: :silence) if text.blank?

      Result.new(text: text, error: nil)
    rescue Llm::RateLimitError => e
      Rails.logger.warn "[Transcriber] #{e.message}"
      Result.new(text: nil, error: :failed)
    rescue Llm::Error => e
      Rails.logger.error "[Transcriber] #{e.message}"
      Result.new(text: nil, error: :failed)
    end

    private_class_method def self.recording?(audio)
      audio.respond_to?(:original_filename) && audio.size > 0
    end
  end
end
