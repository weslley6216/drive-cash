module Llm
  module Adapters
    class Gemini < BaseAdapter
      BASE_URL = 'https://generativelanguage.googleapis.com'.freeze
      DEFAULT_MODEL = 'gemini-3-flash-preview'.freeze

      def chat(messages:, tools: [], system: nil)
        model = ENV.fetch('GEMINI_MODEL', DEFAULT_MODEL)

        Rails.logger.info "[Gemini] Requesting #{model}"
        response = send_request(connection, endpoint(model), build_payload(messages, tools, system))

        handle_error!(response) if response.status != 200 || response.body['error']

        normalize(response.body)
      end

      def read_image(image:, prompt:)
        model = ENV.fetch('GEMINI_MODEL', DEFAULT_MODEL)

        Rails.logger.info "[Gemini] Reading image with #{model}"
        response = send_request(connection, endpoint(model), build_image_payload(image, prompt))

        handle_error!(response) if response.status != 200 || response.body['error']

        normalize_image_answer(response.body)
      end

      private

      def api_key
        ENV.fetch('GEMINI_API_KEY') { raise Llm::ConfigurationError, 'GEMINI_API_KEY is not set.' }
      end

      def endpoint(model) = "/v1beta/models/#{model}:generateContent?key=#{api_key}"

      def connection
        build_connection(BASE_URL)
      end

      def build_image_payload(image, prompt)
        {
          contents:         [{ role: 'user', parts: [
            { text: prompt },
            { inline_data: { mime_type: image.mime_type, data: image.base64 } }
          ] }],
          generationConfig: { responseMimeType: 'application/json' }
        }
      end

      def normalize_image_answer(body)
        text = body.dig('candidates', 0, 'content', 'parts', 0, 'text')
        JSON.parse(text)
      rescue JSON::ParserError, TypeError
        raise Llm::Error, 'Gemini did not answer with JSON.'
      end

      def build_payload(messages, tools, system)
        payload = {}
        payload[:systemInstruction] = { parts: [{ text: system }] } if system.present?
        payload[:contents] = messages.map { |msg| { role: normalize_role(msg[:role]), parts: [{ text: msg[:content].to_s }] } }
        payload[:tools] = [{ functionDeclarations: tools }] if tools.any?
        payload
      end

      def normalize_role(role)
        role.to_s == 'assistant' ? 'model' : 'user'
      end

      def handle_error!(response)
        body = response.body || {}
        error_msg = body.dig('error', 'message') || "HTTP #{response.status}"

        raise Llm::QuotaExhaustedError, error_msg if daily_quota_exhausted?(body)

        if RATE_LIMIT_STATUSES.include?(response.status) || error_msg.match?(/high demand/i)
          raise Llm::RateLimitError, error_msg
        else
          raise Llm::Error, error_msg
        end
      end

      def daily_quota_exhausted?(body)
        Array(body.dig('error', 'details')).any? do |detail|
          detail['@type'].to_s.end_with?('google.rpc.QuotaFailure') &&
            Array(detail['violations']).any? { |violation| violation['quotaId'].to_s.include?('PerDay') }
        end
      end

      def normalize(body)
        candidate = body.dig('candidates', 0)
        return { type: :text, content: '' } unless candidate

        parts = candidate.dig('content', 'parts') || []
        function_parts = parts.select { |part| part['functionCall'] }

        if function_parts.any?
          calls = function_parts.map do |part|
            call = part['functionCall']
            { name: call['name'], input: call['args'] || {} }
          end

          first = calls.first
          Rails.logger.info "[Gemini] Tool call: #{first[:name]} (#{calls.size} total)"

          text_parts = parts.reject { |part| part['functionCall'] }
          text_before = text_parts.map { |part| part['text'].to_s }.join.strip.presence

          result = { type: :tool_use, tool_name: first[:name], tool_input: first[:input] }
          result[:extra_calls] = calls.drop(1) if calls.size > 1
          result[:text_before] = text_before
          result
        else
          part = parts.first
          return { type: :text, content: '' } unless part

          content = part['text'].to_s.strip
          content = sanitize_function_leaks(content)
          { type: :text, content: content }
        end
      end
    end
  end
end
