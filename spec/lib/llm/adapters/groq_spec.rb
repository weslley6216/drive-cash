require 'rails_helper'

RSpec.describe Llm::Adapters::Groq do
  subject(:adapter) { described_class.new }

  let(:messages) { [{ role: 'user', content: 'Hello' }] }

  describe '#chat' do
    let(:response_mock) { instance_double(Faraday::Response) }
    let(:connection_mock) { instance_double(Faraday::Connection) }
    let(:builder_mock) { double('FaradayBuilder', request: true, response: true, adapter: true) }

    before do
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with('GROQ_API_KEY').and_return('fake-key')
      allow(ENV).to receive(:fetch).with('GROQ_MODEL', anything).and_return('groq-test-model')
      allow(Faraday).to receive(:new).and_yield(builder_mock).and_return(connection_mock)
      allow(connection_mock).to receive(:post).and_return(response_mock)
    end

    context 'when the API returns a text response' do
      before do
        allow(response_mock).to receive(:status).and_return(200)
        allow(response_mock).to receive(:body).and_return({
          'choices' => [{ 'message' => { 'content' => 'Hello!' } }]
        })
      end

      it 'returns a normalized hash with type :text' do
        result = adapter.chat(messages: messages)

        expect(result).to eq({ type: :text, content: 'Hello!' })
      end
    end

    context 'when the text response leaks function syntax' do
      before { allow(response_mock).to receive(:status).and_return(200) }

      it 'strips XML-style function tags from the content' do
        allow(response_mock).to receive(:body).and_return({
          'choices' => [{ 'message' => { 'content' => 'Hello <function name="test">body</function> world' } }]
        })

        result = adapter.chat(messages: messages)

        expect(result[:content]).to eq('Hello  world')
      end

      it 'strips JSON-style field leaks from the content' do
        allow(response_mock).to receive(:body).and_return({
          'choices' => [{ 'message' => { 'content' => 'Done. {"amount": 50.0} ok' } }]
        })

        result = adapter.chat(messages: messages)

        expect(result[:content]).to eq('Done.  ok')
      end
    end

    context 'when the API returns a tool call' do
      before do
        allow(response_mock).to receive(:status).and_return(200)
        allow(response_mock).to receive(:body).and_return({
          'choices' => [{ 'message' => {
            'tool_calls' => [{ 'function' => { 'name' => 'create_expense', 'arguments' => '{"amount":45}' } }]
          } }]
        })
      end

      it 'returns a normalized hash with type :tool_use and preserves the JSON-parsed amount type' do
        result = adapter.chat(messages: messages)

        expect(result[:type]).to eq(:tool_use)
        expect(result[:tool_name]).to eq('create_expense')
        expect(result[:tool_input]).to eq({ 'amount' => 45 })
        expect(result[:tool_input]['amount']).to be_a(Integer)
      end
    end

    context 'when the tool call arguments are malformed JSON' do
      before do
        allow(response_mock).to receive(:status).and_return(200)
        allow(response_mock).to receive(:body).and_return({
          'choices' => [{ 'message' => {
            'tool_calls' => [{ 'function' => { 'name' => 'f', 'arguments' => '{' } }]
          } }]
        })
      end

      it 'returns an empty text response' do
        result = adapter.chat(messages: messages)

        expect(result[:type]).to eq(:text)
        expect(result[:content]).to eq('')
      end
    end

    context 'when the API returns 429' do
      before do
        allow(response_mock).to receive(:status).and_return(429)
        allow(response_mock).to receive(:body).and_return({ 'error' => { 'message' => 'Rate limit' } })
      end

      it 'raises Llm::RateLimitError' do
        expect { adapter.chat(messages: messages) }.to raise_error(Llm::RateLimitError)
      end
    end

    context 'when the daily token quota is exhausted' do
      before do
        allow(response_mock).to receive(:status).and_return(429)
        allow(response_mock).to receive(:body).and_return({
          'error' => {
            'message' => 'Rate limit reached for model `openai/gpt-oss-120b` in organization `org_test` service tier `on_demand` ' \
                         'on tokens per day (TPD): Limit 200000, Used 199532, Requested 4120. Please try again in 26m11.52s.',
            'type'    => 'tokens',
            'code'    => 'rate_limit_exceeded'
          }
        })
      end

      it 'raises Llm::QuotaExhaustedError' do
        expect { adapter.chat(messages: messages) }.to raise_error(Llm::QuotaExhaustedError, /tokens per day \(TPD\)/)
      end
    end

    context 'when the daily request quota is exhausted' do
      before do
        allow(response_mock).to receive(:status).and_return(429)
        allow(response_mock).to receive(:body).and_return({
          'error' => {
            'message' => 'Rate limit reached for model `openai/gpt-oss-120b` in organization `org_test` service tier `on_demand` ' \
                         'on requests per day (RPD): Limit 1000, Used 1000, Requested 1. Please try again in 1m26.4s.',
            'type'    => 'requests',
            'code'    => 'rate_limit_exceeded'
          }
        })
      end

      it 'raises Llm::QuotaExhaustedError' do
        expect { adapter.chat(messages: messages) }.to raise_error(Llm::QuotaExhaustedError, /requests per day \(RPD\)/)
      end
    end

    context 'when the per-minute token limit is hit' do
      before do
        allow(response_mock).to receive(:status).and_return(429)
        allow(response_mock).to receive(:body).and_return({
          'error' => {
            'message' => 'Rate limit reached for model `openai/gpt-oss-120b` in organization `org_test` service tier `on_demand` ' \
                         'on tokens per minute (TPM): Limit 8000, Used 6512, Requested 3480. Please try again in 14.94s.',
            'type'    => 'tokens',
            'code'    => 'rate_limit_exceeded'
          }
        })
      end

      it 'raises a plain Llm::RateLimitError' do
        expect { adapter.chat(messages: messages) }.to raise_error { |error| expect(error.class).to eq(Llm::RateLimitError) }
      end
    end

    context 'when the API returns a generic error' do
      before do
        allow(response_mock).to receive(:status).and_return(400)
        allow(response_mock).to receive(:body).and_return({ 'error' => { 'message' => 'Bad Request' } })
      end

      it 'raises Llm::Error' do
        expect { adapter.chat(messages: messages) }.to raise_error(Llm::Error, /Bad Request/)
      end
    end

    context 'when GROQ_API_KEY is not set' do
      before { allow(ENV).to receive(:fetch).with('GROQ_API_KEY').and_yield }

      it 'raises Llm::ConfigurationError' do
        expect { adapter.chat(messages: messages) }.to raise_error(Llm::ConfigurationError, /GROQ_API_KEY is not set/)
      end
    end

    context 'when the network fails before Groq answers' do
      it 'wraps a connection failure in Llm::Error' do
        allow(connection_mock).to receive(:post).and_raise(Faraday::ConnectionFailed, 'Network is unreachable')

        expect { adapter.chat(messages: messages) }.to raise_error(Llm::Error, /Network is unreachable/)
      end

      it 'wraps a timeout in Llm::Error' do
        allow(connection_mock).to receive(:post).and_raise(Faraday::TimeoutError, 'execution expired')

        expect { adapter.chat(messages: messages) }.to raise_error(Llm::Error, /execution expired/)
      end
    end

    context 'when LLM returns text alongside a tool call' do
      it 'includes text_before in the result' do
        allow(response_mock).to receive(:status).and_return(200)
        allow(response_mock).to receive(:body).and_return({
          'choices' => [{
            'message' => {
              'tool_calls' => [{ 'function' => { 'name' => 'create_earning', 'arguments' => '{"amount":80}' } }],
              'content'    => 'E o iFood de R$ 45, registro também?'
            }
          }]
        })

        result = adapter.chat(messages: messages)

        expect(result[:text_before]).to eq('E o iFood de R$ 45, registro também?')
      end

      it 'sets text_before to nil when content is blank' do
        allow(response_mock).to receive(:status).and_return(200)
        allow(response_mock).to receive(:body).and_return({
          'choices' => [{
            'message' => {
              'tool_calls' => [{ 'function' => { 'name' => 'create_earning', 'arguments' => '{"amount":80}' } }],
              'content'    => nil
            }
          }]
        })

        result = adapter.chat(messages: messages)

        expect(result[:text_before]).to be_nil
      end
    end

    context 'when GROQ_MODEL is not set' do
      before do
        allow(ENV).to receive(:fetch).with('GROQ_MODEL', anything) { |_key, default| default }
        allow(response_mock).to receive(:status).and_return(200)
        allow(response_mock).to receive(:body).and_return({})
      end

      it 'sends the default gpt-oss-120b model in the payload' do
        adapter.chat(messages: messages)

        expect(connection_mock).to have_received(:post).with('chat/completions', hash_including(model: 'openai/gpt-oss-120b'))
      end
    end

    context 'when GROQ_MODEL is set' do
      before do
        allow(response_mock).to receive(:status).and_return(200)
        allow(response_mock).to receive(:body).and_return({})
      end

      it 'sends the configured model in the payload' do
        adapter.chat(messages: messages)

        expect(connection_mock).to have_received(:post).with('chat/completions', hash_including(model: 'groq-test-model'))
      end
    end

    context 'when the response carries a separate reasoning field' do
      before { allow(response_mock).to receive(:status).and_return(200) }

      it 'keeps the reasoning out of text_before on a tool call' do
        allow(response_mock).to receive(:body).and_return({
          'choices' => [{ 'message' => {
            'reasoning'  => 'The user spent 50 on fuel, call create_expense.',
            'content'    => nil,
            'tool_calls' => [{ 'function' => { 'name' => 'create_expense', 'arguments' => '{"amount":50}' } }]
          } }]
        })

        result = adapter.chat(messages: messages)

        expect(result).to include(type: :tool_use, tool_name: 'create_expense', tool_input: { 'amount' => 50 }, text_before: nil)
      end

      it 'returns only the content on a text answer' do
        allow(response_mock).to receive(:body).and_return({
          'choices' => [{ 'message' => {
            'reasoning' => 'The user asks about earnings.',
            'content'   => 'Você ganhou R$ 120 este mês.'
          } }]
        })

        result = adapter.chat(messages: messages)

        expect(result).to eq({ type: :text, content: 'Você ganhou R$ 120 este mês.' })
      end
    end

    context 'when tools are provided' do
      let(:tools) do
        [{
          name:       'test_tool',
          parameters: {
            type:       'OBJECT',
            properties: { amount: { type: 'NUMBER' }, notes: { type: 'STRING' } },
            required:   ['amount']
          }
        }]
      end

      it 'lowercases the schema types and makes only the optional properties nullable' do
        allow(response_mock).to receive(:status).and_return(200)
        allow(response_mock).to receive(:body).and_return({})

        adapter.chat(messages: messages, tools: tools)

        expect(connection_mock).to have_received(:post).with(
          'chat/completions',
          hash_including(
            tools: [{
              type:     'function',
              function: {
                name:       'test_tool',
                parameters: {
                  type:       'object',
                  properties: { amount: { type: 'number' }, notes: { type: ['string', 'null'] } },
                  required:   ['amount']
                }
              }
            }]
          )
        )
      end

      it 'normalizes the schema of the objects inside an array property' do
        allow(response_mock).to receive(:status).and_return(200)
        allow(response_mock).to receive(:body).and_return({})
        array_tool = {
          name:       'batch_tool',
          parameters: {
            type:       'OBJECT',
            properties: {
              items: {
                type:  'ARRAY',
                items: {
                  type:       'OBJECT',
                  properties: { amount: { type: 'NUMBER' }, notes: { type: 'STRING' } },
                  required:   ['amount']
                }
              }
            },
            required:   ['items']
          }
        }

        adapter.chat(messages: messages, tools: [array_tool])

        expect(connection_mock).to have_received(:post).with(
          'chat/completions',
          hash_including(tools: [{
            type:     'function',
            function: {
              name:       'batch_tool',
              parameters: {
                type:       'object',
                properties: {
                  items: {
                    type:  'array',
                    items: {
                      type:       'object',
                      properties: { amount: { type: 'number' }, notes: { type: ['string', 'null'] } },
                      required:   ['amount']
                    }
                  }
                },
                required:   ['items']
              }
            }
          }])
        )
      end
    end

    context 'when a tool call sends null for an optional field' do
      before do
        allow(response_mock).to receive(:status).and_return(200)
        allow(response_mock).to receive(:body).and_return({
          'choices' => [{ 'message' => {
            'tool_calls' => [
              { 'function' => { 'name' => 'create_earning', 'arguments' => '{"amount":120,"platform":"shopee","notes":null}' } },
              { 'function' => { 'name' => 'create_expense', 'arguments' => '{"amount":60,"vendor":"Ipiranga","description":null}' } }
            ]
          } }]
        })
      end

      it 'drops the null keys from every tool input' do
        result = adapter.chat(messages: messages)

        expect(result[:tool_input]).to eq({ 'amount' => 120, 'platform' => 'shopee' })
        expect(result[:extra_calls]).to eq([{ name: 'create_expense', input: { 'amount' => 60, 'vendor' => 'Ipiranga' } }])
      end
    end
  end

  describe '#transcribe' do
    let(:audio) { Rack::Test::UploadedFile.new(file_fixture('voice_sample.webm'), 'audio/webm') }
    let(:response_mock) { instance_double(Faraday::Response) }
    let(:connection_mock) { instance_double(Faraday::Connection) }
    let(:builder_mock) { double('FaradayBuilder', request: true, response: true, adapter: true) }

    before do
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with('GROQ_API_KEY').and_return('fake-key')
      allow(Faraday).to receive(:new).and_yield(builder_mock).and_return(connection_mock)
      allow(connection_mock).to receive(:post).and_return(response_mock)
    end

    context 'when Groq transcribes the audio' do
      before do
        allow(response_mock).to receive(:status).and_return(200)
        allow(response_mock).to receive(:body).and_return({ 'text' => ' Abasteci 80 no Orense. ' })
      end

      it 'returns the stripped text' do
        expect(adapter.transcribe(audio: audio)).to eq('Abasteci 80 no Orense.')
      end

      it 'uploads the audio as multipart to the Whisper model in Portuguese' do
        adapter.transcribe(audio: audio)

        expect(builder_mock).to have_received(:request).with(:multipart)
        expect(connection_mock).to have_received(:post).with(
          'audio/transcriptions',
          hash_including(
            model:           'whisper-large-v3-turbo',
            language:        'pt',
            response_format: 'json',
            file:            an_instance_of(Faraday::Multipart::FilePart)
          )
        )
      end
    end

    context 'when GROQ_TRANSCRIPTION_MODEL is set' do
      before do
        allow(ENV).to receive(:fetch).with('GROQ_TRANSCRIPTION_MODEL', anything).and_return('whisper-large-v3')
        allow(response_mock).to receive(:status).and_return(200)
        allow(response_mock).to receive(:body).and_return({ 'text' => 'ok' })
      end

      it 'transcribes with the configured model' do
        adapter.transcribe(audio: audio)

        expect(connection_mock).to have_received(:post).with('audio/transcriptions', hash_including(model: 'whisper-large-v3'))
      end
    end

    context 'when the audio rate limit is hit' do
      before do
        allow(response_mock).to receive(:status).and_return(429)
        allow(response_mock).to receive(:body).and_return({ 'error' => { 'message' => 'Rate limit reached on audio seconds per hour (ASH)' } })
      end

      it 'raises Llm::RateLimitError' do
        expect { adapter.transcribe(audio: audio) }.to raise_error(Llm::RateLimitError, /audio seconds per hour/)
      end
    end

    context 'when the daily audio quota is used up' do
      before do
        allow(response_mock).to receive(:status).and_return(429)
        allow(response_mock).to receive(:body).and_return({ 'error' => { 'message' => 'Rate limit reached on audio seconds per day (ASD)' } })
      end

      it 'raises Llm::QuotaExhaustedError' do
        expect { adapter.transcribe(audio: audio) }.to raise_error(Llm::QuotaExhaustedError, /audio seconds per day \(ASD\)/)
      end
    end

    context 'when Groq rejects the audio' do
      before do
        allow(response_mock).to receive(:status).and_return(400)
        allow(response_mock).to receive(:body).and_return({ 'error' => { 'message' => 'file must be one of the following types' } })
      end

      it 'raises Llm::Error' do
        expect { adapter.transcribe(audio: audio) }.to raise_error(Llm::Error, /file must be one of/)
      end
    end

    context 'when the network fails before Groq answers' do
      it 'wraps the failure in Llm::Error' do
        allow(connection_mock).to receive(:post).and_raise(Faraday::ConnectionFailed, 'Network is unreachable')

        expect { adapter.transcribe(audio: audio) }.to raise_error(Llm::Error, /Network is unreachable/)
      end
    end

    context 'when GROQ_API_KEY is not set' do
      before { allow(ENV).to receive(:fetch).with('GROQ_API_KEY').and_yield }

      it 'raises Llm::ConfigurationError' do
        expect { adapter.transcribe(audio: audio) }.to raise_error(Llm::ConfigurationError, /GROQ_API_KEY is not set/)
      end
    end
  end

  describe '#read_image' do
    let(:image) { Vehicles::OdometerPhoto.parse("data:image/jpeg;base64,#{Base64.strict_encode64('jpeg-bytes')}") }
    let(:response_mock) { instance_double(Faraday::Response) }
    let(:connection_mock) { instance_double(Faraday::Connection) }
    let(:builder_mock) { double('FaradayBuilder', request: true, response: true, adapter: true) }

    before do
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with('GROQ_API_KEY').and_return('fake-key')
      allow(Faraday).to receive(:new).and_yield(builder_mock).and_return(connection_mock)
      allow(connection_mock).to receive(:post).and_return(response_mock)
    end

    context 'when Groq answers the JSON asked for' do
      before do
        allow(response_mock).to receive(:status).and_return(200)
        allow(response_mock).to receive(:body).and_return({ 'choices' => [{ 'message' => { 'content' => '{"odometer_km": 161482}' } }] })
      end

      it 'returns the parsed JSON answer' do
        expect(adapter.read_image(image: image, prompt: 'Leia o odômetro')).to eq({ 'odometer_km' => 161_482 })
      end

      it 'sends the image as a data url to the default vision model asking for a JSON object' do
        adapter.read_image(image: image, prompt: 'Leia o odômetro')

        expect(connection_mock).to have_received(:post).with('chat/completions', hash_including(
          model:           'qwen/qwen3.8-27b',
          messages:        [{ role: 'user', content: [
            { type: 'text', text: 'Leia o odômetro' },
            { type: 'image_url', image_url: { url: image.data_url } }
          ] }],
          response_format: { type: 'json_object' }
        ))
      end
    end

    context 'when GROQ_VISION_MODEL is set' do
      before do
        allow(ENV).to receive(:fetch).with('GROQ_VISION_MODEL', anything).and_return('meta-llama/vision-test')
        allow(response_mock).to receive(:status).and_return(200)
        allow(response_mock).to receive(:body).and_return({ 'choices' => [{ 'message' => { 'content' => '{"odometer_km": null}' } }] })
      end

      it 'reads with the configured model' do
        adapter.read_image(image: image, prompt: 'Leia o odômetro')

        expect(connection_mock).to have_received(:post).with('chat/completions', hash_including(model: 'meta-llama/vision-test'))
      end
    end

    context 'when Groq answers something other than JSON' do
      before do
        allow(response_mock).to receive(:status).and_return(200)
        allow(response_mock).to receive(:body).and_return({ 'choices' => [{ 'message' => { 'content' => 'não sei' } }] })
      end

      it 'raises Llm::Error so the next provider is tried' do
        expect { adapter.read_image(image: image, prompt: 'Leia o odômetro') }.to raise_error(Llm::Error, /JSON/)
      end
    end

    context 'when the per-minute token limit is hit' do
      before do
        allow(response_mock).to receive(:status).and_return(429)
        allow(response_mock).to receive(:body).and_return({ 'error' => { 'message' => 'Rate limit reached on tokens per minute (TPM)' } })
      end

      it 'raises Llm::RateLimitError' do
        expect { adapter.read_image(image: image, prompt: 'Leia o odômetro') }.to raise_error(Llm::RateLimitError, /tokens per minute/)
      end
    end
  end

  describe '#chat against the recorded Groq API' do
    context 'when Groq answers in plain text', vcr: { cassette_name: 'llm/groq/text_answer' } do
      it 'returns a normalized text response' do
        result = adapter.chat(messages: [{ role: 'user', content: 'Responda apenas com a palavra: ok' }])

        expect(result[:type]).to eq(:text)
        expect(result[:content]).to be_present
      end
    end

    context 'when Groq calls a registered tool', vcr: { cassette_name: 'llm/groq/tool_call' } do
      it 'returns the tool call with the JSON-parsed input' do
        result = adapter.chat(
          messages: [{ role: 'user', content: 'gastei R$ 50 de gasolina no posto Ipiranga hoje' }],
          tools:    Ai::Tools::Registry.declarations,
          system:   'Você registra gastos e ganhos usando as ferramentas. Hoje é 2026-11-16.'
        )

        expect(result).to include(type: :tool_use, tool_name: 'create_expense')
        expect(result[:tool_input]).to include('amount' => 50, 'category' => 'fuel')
      end
    end
  end

  describe '#transcribe against the recorded Groq API' do
    context 'when Groq transcribes a spoken sample', vcr: { cassette_name: 'llm/groq/transcription' } do
      it 'returns the transcribed text' do
        result = adapter.transcribe(audio: Rack::Test::UploadedFile.new(file_fixture('voice_sample.webm'), 'audio/webm'))

        expect(result).to be_a(String).and be_present
      end
    end
  end

  describe '#read_image against the recorded Groq API' do
    context 'when Groq reads a dashboard photo', vcr: { cassette_name: 'llm/groq/odometer_reading' } do
      it 'returns the odometer total, not the trip' do
        photo = Vehicles::OdometerPhoto.parse("data:image/jpeg;base64,#{Base64.strict_encode64(file_fixture('odometer.jpg').binread)}")

        result = adapter.read_image(image: photo, prompt: Rails.root.join('app/services/ai/prompts/odometer_reading.txt').read)

        expect(result).to eq({ 'odometer_km' => 161_482 })
      end
    end
  end
end
