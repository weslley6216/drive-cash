require 'rails_helper'

RSpec.describe Ai::Transcriber do
  let(:audio) { Rack::Test::UploadedFile.new(file_fixture('voice_sample.webm'), 'audio/webm') }

  before { allow(Llm::Client).to receive(:transcribe).and_return(' abasteci 80 no Orense ') }

  describe '.call' do
    it 'returns the stripped transcription of the recording' do
      result = described_class.call(audio)

      expect(result).to have_attributes(success?: true, text: 'abasteci 80 no Orense', error: nil)
      expect(Llm::Client).to have_received(:transcribe).with(audio: audio)
    end

    context 'when no recording arrives' do
      it 'reports silence without calling the LLM' do
        result = described_class.call(nil)

        expect(result).to have_attributes(success?: false, error: :silence)
        expect(Llm::Client).not_to have_received(:transcribe)
      end
    end

    context 'when the audio field carries plain text' do
      it 'reports silence without calling the LLM' do
        result = described_class.call('abasteci 80')

        expect(result).to have_attributes(success?: false, error: :silence)
        expect(Llm::Client).not_to have_received(:transcribe)
      end
    end

    context 'when the recording is empty' do
      let(:audio) { Rack::Test::UploadedFile.new(StringIO.new(''), 'audio/webm', original_filename: 'voice.webm') }

      it 'reports silence without calling the LLM' do
        result = described_class.call(audio)

        expect(result).to have_attributes(success?: false, error: :silence)
        expect(Llm::Client).not_to have_received(:transcribe)
      end
    end

    context 'when the recording is larger than the upload cap' do
      before { stub_const('Ai::Transcriber::MAX_AUDIO_BYTES', 10) }

      it 'reports a failure without calling the LLM' do
        result = described_class.call(audio)

        expect(result).to have_attributes(success?: false, error: :failed)
        expect(Llm::Client).not_to have_received(:transcribe)
      end
    end

    context 'when Whisper hears nothing' do
      before { allow(Llm::Client).to receive(:transcribe).and_return('   ') }

      it 'reports silence' do
        expect(described_class.call(audio)).to have_attributes(success?: false, error: :silence)
      end
    end

    context 'when the Groq audio quota is exhausted' do
      before do
        allow(Llm::Client).to receive(:transcribe).and_raise(Llm::QuotaExhaustedError, 'audio seconds per day (ASD)')
        allow(Rails.logger).to receive(:warn)
      end

      it 'reports a failure and logs a warning' do
        result = described_class.call(audio)

        expect(result).to have_attributes(success?: false, error: :failed)
        expect(Rails.logger).to have_received(:warn).with(/\[Transcriber\].*audio seconds per day/)
      end
    end

    context 'when Groq fails' do
      before do
        allow(Llm::Client).to receive(:transcribe).and_raise(Llm::Error, 'HTTP 500')
        allow(Rails.logger).to receive(:error)
      end

      it 'reports a failure and logs an error' do
        result = described_class.call(audio)

        expect(result).to have_attributes(success?: false, error: :failed)
        expect(Rails.logger).to have_received(:error).with(/\[Transcriber\].*HTTP 500/)
      end
    end
  end
end
