module Llm
  class Client
    ADAPTERS = {
      'groq'   => -> { Adapters::Groq },
      'gemini' => -> { Adapters::Gemini }
    }.freeze

    def self.transcribe(audio:) = Adapters::Groq.new.transcribe(audio: audio)

    def self.chat(messages:, tools: [], system: nil)
      with_fallback { |adapter| adapter.chat(messages: messages, tools: tools, system: system) }
    end

    def self.read_image(image:, prompt:)
      with_fallback { |adapter| adapter.read_image(image: image, prompt: prompt) }
    end

    private_class_method def self.with_fallback
      last_error = nil

      adapter_chain.each do |adapter_class|
        return yield(adapter_class.new)
      rescue Llm::RateLimitError => e
        Rails.logger.warn "[LLM] #{adapter_class.name} rate limited: #{e.message}. Trying next provider."
        last_error = e
      rescue Llm::Error => e
        Rails.logger.error "[LLM] #{adapter_class.name} failed: #{e.message}. Trying next provider."
        last_error = e
      end

      raise last_error || Llm::Error.new('No LLM provider available.')
    end

    private_class_method def self.adapter_chain
      providers = [
        ENV.fetch('LLM_PROVIDER', nil),
        ENV.fetch('LLM_FALLBACK', nil)
      ].compact

      raise Llm::ConfigurationError, 'LLM_PROVIDER is not set.' if providers.empty?

      providers.map do |name|
        ADAPTERS.fetch(name) { raise Llm::ConfigurationError, "Unknown LLM provider: '#{name}'." }.call
      end
    end
  end
end
