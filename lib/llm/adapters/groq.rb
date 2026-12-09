module Llm
  module Adapters
    class Groq < BaseAdapter
      BASE_URL = 'https://api.groq.com/openai/v1'.freeze
      DAILY_QUOTA_PATTERN = /per day \((?:TPD|RPD|ASD)\)/
      TRANSCRIPTION_LANGUAGE = 'pt'.freeze

      def chat(messages:, tools: [], system: nil)
        Rails.logger.info "[Groq] Requesting #{model}"

        payload = build_payload(messages, tools, system)
        response = send_request(connection(api_key), 'chat/completions', payload)

        handle_error!(response) if response.status != 200

        normalize(response.body)
      end

      def transcribe(audio:)
        Rails.logger.info "[Groq] Transcribing with #{transcription_model}"

        payload = {
          file:            Faraday::Multipart::FilePart.new(audio.to_io, audio.content_type, audio.original_filename),
          model:           transcription_model,
          language:        TRANSCRIPTION_LANGUAGE,
          response_format: 'json'
        }
        response = send_request(connection(api_key, encoding: :multipart), 'audio/transcriptions', payload)

        handle_error!(response) if response.status != 200

        response.body['text'].to_s.strip
      end

      def read_image(image:, prompt:)
        Rails.logger.info "[Groq] Reading image with #{vision_model}"

        payload = {
          model:           vision_model,
          messages:        [{ role: 'user', content: [
            { type: 'text', text: prompt },
            { type: 'image_url', image_url: { url: image.data_url } }
          ] }],
          response_format: { type: 'json_object' }
        }
        response = send_request(connection(api_key), 'chat/completions', payload)

        handle_error!(response) if response.status != 200

        normalize_image_answer(response.body)
      end

      private

      def api_key
        ENV.fetch('GROQ_API_KEY') { raise Llm::ConfigurationError, 'GROQ_API_KEY is not set.' }
      end

      def model
        ENV.fetch('GROQ_MODEL', 'openai/gpt-oss-120b')
      end

      def vision_model
        ENV.fetch('GROQ_VISION_MODEL', 'qwen/qwen3.8-27b')
      end

      def normalize_image_answer(body)
        JSON.parse(body.dig('choices', 0, 'message', 'content').to_s)
      rescue JSON::ParserError
        raise Llm::Error, 'Groq did not answer with JSON.'
      end

      def transcription_model
        ENV.fetch('GROQ_TRANSCRIPTION_MODEL', 'whisper-large-v3-turbo')
      end

      def connection(api_key, encoding: :json)
        build_connection(BASE_URL, encoding: encoding) do |conn|
          conn.request :authorization, 'Bearer', api_key
        end
      end

      def build_payload(messages, tools, system)
        payload = { model: model, messages: [] }
        payload[:messages] << { role: 'system', content: system } if system.present?
        payload[:messages] += messages.map { |message| { role: message[:role], content: message[:content] } }
        payload[:tools] = tools.map { |tool| { type: 'function', function: normalize_schema(tool) } } if tools.any?
        payload
      end

      def normalize_schema(tool)
        adapted = tool.deep_dup
        adapted[:parameters] = normalize_object(adapted[:parameters]) if adapted[:parameters]
        adapted
      end

      def normalize_object(object)
        object[:type] = object[:type].to_s.downcase if object[:type]
        required = object[:required] || []
        object[:properties]&.each do |name, property|
          normalize_property(property, required: required.include?(name.to_s))
        end
        object
      end

      def normalize_property(property, required:)
        return unless property[:type]

        downcased = property[:type].to_s.downcase
        normalize_object(property[:items]) if downcased == 'array' && property[:items]
        property[:type] = required ? downcased : [downcased, 'null']
      end

      def handle_error!(response)
        error_msg = response.body.dig('error', 'message') || "HTTP #{response.status}"

        raise Llm::QuotaExhaustedError, error_msg if response.status == 429 && error_msg.match?(DAILY_QUOTA_PATTERN)

        if RATE_LIMIT_STATUSES.include?(response.status)
          raise Llm::RateLimitError, error_msg
        else
          raise Llm::Error, error_msg
        end
      end

      def normalize(body)
        message = body.dig('choices', 0, 'message')
        return { type: :text, content: '' } unless message

        if message['tool_calls']
          calls = message['tool_calls'].map do |tc|
            { name: tc.dig('function', 'name'), input: JSON.parse(tc.dig('function', 'arguments')).compact }
          end

          first = calls.first
          Rails.logger.info "[Groq] Tool call: #{first[:name]} (#{calls.size} total)"

          result = { type: :tool_use, tool_name: first[:name], tool_input: first[:input] }
          result[:extra_calls] = calls.drop(1) if calls.size > 1
          result[:text_before] = message['content'].to_s.strip.presence
          result
        else
          content = message['content'].to_s.strip
          content = sanitize_function_leaks(content)
          { type: :text, content: content }
        end
      rescue JSON::ParserError
        { type: :text, content: '' }
      end
    end
  end
end
