require 'rails_helper'

RSpec.describe Vehicles::OdometerReader do
  let(:data_url) { "data:image/jpeg;base64,#{Base64.strict_encode64('jpeg-bytes')}" }

  describe '.call' do
    it 'returns the km the vision model read from the photo' do
      allow(Llm::Client).to receive(:read_image).and_return({ 'odometer_km' => 161_482 })

      expect(described_class.call(photo: data_url)).to eq(161_482)
    end

    it 'sends the photo with the odometer reading prompt' do
      allow(Llm::Client).to receive(:read_image).and_return({ 'odometer_km' => 161_482 })

      described_class.call(photo: data_url)

      expect(Llm::Client).to have_received(:read_image).with(
        image:  Vehicles::OdometerPhoto.parse(data_url),
        prompt: Rails.root.join('app/services/ai/prompts/odometer_reading.txt').read
      )
    end

    it 'returns nil when the model could not read the panel' do
      allow(Llm::Client).to receive(:read_image).and_return({ 'odometer_km' => nil })

      expect(described_class.call(photo: data_url)).to be_nil
    end

    it 'returns nil when the model answers something that is not a km' do
      allow(Llm::Client).to receive(:read_image).and_return({ 'odometer_km' => 'ilegível' })

      expect(described_class.call(photo: data_url)).to be_nil
    end

    it 'returns nil when the model answers json that is not an object' do
      allow(Llm::Client).to receive(:read_image).and_return([161_482])

      expect(described_class.call(photo: data_url)).to be_nil
    end

    it 'returns nil when every provider fails' do
      allow(Llm::Client).to receive(:read_image).and_raise(Llm::RateLimitError, 'busy')

      expect(described_class.call(photo: data_url)).to be_nil
    end

    it 'logs the photo it received and the km the model answered' do
      allow(Llm::Client).to receive(:read_image).and_return({ 'odometer_km' => 161_482 })
      allow(Vehicles::OdometerReadingLog).to receive(:server)

      described_class.call(photo: data_url)

      expect(Vehicles::OdometerReadingLog).to have_received(:server)
        .with('photo_received', mime: 'image/jpeg', chars: data_url.length)
      expect(Vehicles::OdometerReadingLog).to have_received(:server)
        .with('model_answered', km: '161482', ms: kind_of(Integer))
    end

    it 'logs the provider error when every provider fails' do
      allow(Llm::Client).to receive(:read_image).and_raise(Llm::RateLimitError, 'busy')
      allow(Vehicles::OdometerReadingLog).to receive(:server)

      described_class.call(photo: data_url)

      expect(Vehicles::OdometerReadingLog).to have_received(:server).with('model_failed', error: 'Llm::RateLimitError')
    end

    it 'logs the rejected photo when it is not a readable image' do
      allow(Vehicles::OdometerReadingLog).to receive(:server)

      described_class.call(photo: 'data:image/gif;base64,R0lGODlh')

      expect(Vehicles::OdometerReadingLog).to have_received(:server).with('photo_rejected', chars: 30)
    end

    it 'skips the model when the photo is not a readable image' do
      allow(Llm::Client).to receive(:read_image)

      result = described_class.call(photo: 'data:image/gif;base64,R0lGODlh')

      expect(result).to be_nil
      expect(Llm::Client).not_to have_received(:read_image)
    end
  end
end
