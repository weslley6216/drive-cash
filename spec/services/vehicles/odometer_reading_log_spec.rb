require 'rails_helper'

RSpec.describe Vehicles::OdometerReadingLog do
  before { allow(Rails.logger).to receive(:info) }

  describe '.client' do
    it 'tags a phone event with its attempt and stage' do
      described_class.client(attempt: 'mabc12', stage: 'response', detail: 'status=200 t=3100ms')

      expect(Rails.logger).to have_received(:info)
        .with('[OdometerPhoto] client attempt=mabc12 stage=response status=200 t=3100ms')
    end

    it 'masks characters that could forge another log line' do
      described_class.client(attempt: "x\n[OdometerPhoto] fake", stage: 'sent', detail: '<script>')

      expect(Rails.logger).to have_received(:info)
        .with('[OdometerPhoto] client attempt=x??OdometerPhoto? fake stage=sent ?script?')
    end

    it 'cuts a field longer than 200 characters' do
      described_class.client(attempt: 'a', stage: 'sent', detail: 'x' * 500)

      expect(Rails.logger).to have_received(:info).with("[OdometerPhoto] client attempt=a stage=sent #{'x' * 200}")
    end
  end

  describe '.server' do
    it 'writes a server event with its fields' do
      described_class.server('model_answered', km: 161_482, ms: 1830)

      expect(Rails.logger).to have_received(:info).with('[OdometerPhoto] model_answered km=161482 ms=1830')
    end
  end
end
