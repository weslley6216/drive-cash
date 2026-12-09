require 'rails_helper'

RSpec.describe Llm::Client do
  let(:messages) { [{ role: 'user', content: 'Hello' }] }
  let(:groq_adapter) { instance_double(Llm::Adapters::Groq) }
  let(:gemini_adapter) { instance_double(Llm::Adapters::Gemini) }

  before do
    allow(Llm::Adapters::Groq).to receive(:new).and_return(groq_adapter)
    allow(Llm::Adapters::Gemini).to receive(:new).and_return(gemini_adapter)
  end

  describe '.chat' do
    context 'when LLM_PROVIDER is not set' do
      before { stub_const('ENV', ENV.to_h.merge('LLM_PROVIDER' => nil, 'LLM_FALLBACK' => nil)) }

      it 'raises ConfigurationError' do
        expect { described_class.chat(messages: messages) }.to raise_error(Llm::ConfigurationError, /LLM_PROVIDER is not set/)
      end
    end

    context 'when LLM_PROVIDER=groq and Groq succeeds' do
      before { stub_const('ENV', ENV.to_h.merge('LLM_PROVIDER' => 'groq', 'LLM_FALLBACK' => nil)) }

      it 'returns Groq response without calling Gemini' do
        expect(groq_adapter).to receive(:chat).and_return({ type: :text, content: 'Groq response' })
        expect(gemini_adapter).not_to receive(:chat)

        result = described_class.chat(messages: messages)

        expect(result[:content]).to eq('Groq response')
      end
    end

    context 'when LLM_PROVIDER=groq, LLM_FALLBACK=gemini and Groq fails' do
      before { stub_const('ENV', ENV.to_h.merge('LLM_PROVIDER' => 'groq', 'LLM_FALLBACK' => 'gemini')) }

      it 'falls back to Gemini automatically' do
        allow(groq_adapter).to receive(:chat).and_raise(Llm::RateLimitError, 'Groq busy')
        expect(gemini_adapter).to receive(:chat).and_return({ type: :text, content: 'Gemini response' })

        result = described_class.chat(messages: messages)

        expect(result[:content]).to eq('Gemini response')
      end
    end

    context 'when all providers fail' do
      before { stub_const('ENV', ENV.to_h.merge('LLM_PROVIDER' => 'groq', 'LLM_FALLBACK' => 'gemini')) }

      it 'raises the last captured error' do
        allow(groq_adapter).to receive(:chat).and_raise(Llm::Error, 'Groq error')
        allow(gemini_adapter).to receive(:chat).and_raise(Llm::Error, 'Gemini error')

        expect {
          described_class.chat(messages: messages)
        }.to raise_error(Llm::Error, 'Gemini error')
      end
    end

    context 'when a provider fails and the next one answers' do
      before do
        stub_const('ENV', ENV.to_h.merge('LLM_PROVIDER' => 'groq', 'LLM_FALLBACK' => 'gemini'))
        allow(gemini_adapter).to receive(:chat).and_return({ type: :text, content: 'Gemini response' })
        allow(Rails.logger).to receive(:warn)
        allow(Rails.logger).to receive(:error)
      end

      it 'logs a rate limit as warn' do
        allow(groq_adapter).to receive(:chat).and_raise(Llm::QuotaExhaustedError, 'tokens per day (TPD)')

        described_class.chat(messages: messages)

        expect(Rails.logger).to have_received(:warn).with(/Llm::Adapters::Groq.*tokens per day \(TPD\)/)
        expect(Rails.logger).not_to have_received(:error)
      end

      it 'logs a permanent failure as error with the provider and the message' do
        allow(groq_adapter).to receive(:chat).and_raise(Llm::Error, 'The model `llama-3.3-70b-versatile` has been decommissioned')

        described_class.chat(messages: messages)

        expect(Rails.logger).to have_received(:error).with(/Llm::Adapters::Groq.*decommissioned/)
        expect(Rails.logger).not_to have_received(:warn)
      end
    end

    context 'when an unknown provider is configured' do
      before { stub_const('ENV', ENV.to_h.merge('LLM_PROVIDER' => 'unknown_ai')) }

      it 'raises ConfigurationError' do
        expect { described_class.chat(messages: messages) }.to raise_error(Llm::ConfigurationError, /Unknown LLM provider/)
      end
    end
  end

  describe '.read_image' do
    let(:image) { Vehicles::OdometerPhoto.parse("data:image/jpeg;base64,#{Base64.strict_encode64('jpeg-bytes')}") }

    before { stub_const('ENV', ENV.to_h.merge('LLM_PROVIDER' => 'groq', 'LLM_FALLBACK' => 'gemini')) }

    it 'returns the answer of the primary provider' do
      allow(groq_adapter).to receive(:read_image).with(image: image, prompt: 'Leia').and_return({ 'odometer_km' => 161_482 })

      expect(described_class.read_image(image: image, prompt: 'Leia')).to eq({ 'odometer_km' => 161_482 })
    end

    it 'falls back to the next provider when the primary fails' do
      allow(groq_adapter).to receive(:read_image).and_raise(Llm::RateLimitError, 'Groq busy')
      allow(gemini_adapter).to receive(:read_image).with(image: image, prompt: 'Leia').and_return({ 'odometer_km' => 161_482 })

      expect(described_class.read_image(image: image, prompt: 'Leia')).to eq({ 'odometer_km' => 161_482 })
    end

    it 'raises the last error when every provider fails' do
      allow(groq_adapter).to receive(:read_image).and_raise(Llm::Error, 'Groq error')
      allow(gemini_adapter).to receive(:read_image).and_raise(Llm::Error, 'Gemini error')

      expect { described_class.read_image(image: image, prompt: 'Leia') }.to raise_error(Llm::Error, 'Gemini error')
    end
  end

  describe '.transcribe' do
    let(:audio) { instance_double(ActionDispatch::Http::UploadedFile) }

    it 'transcribes with Groq even when another provider leads the chat' do
      stub_const('ENV', ENV.to_h.merge('LLM_PROVIDER' => 'gemini', 'LLM_FALLBACK' => nil))
      allow(groq_adapter).to receive(:transcribe).with(audio: audio).and_return('abasteci 80')

      result = described_class.transcribe(audio: audio)

      expect(result).to eq('abasteci 80')
    end

    it 'lets a Groq failure reach the caller without falling back to Gemini' do
      allow(groq_adapter).to receive(:transcribe).and_raise(Llm::RateLimitError, 'audio limit')

      expect { described_class.transcribe(audio: audio) }.to raise_error(Llm::RateLimitError, 'audio limit')
    end
  end
end
