require 'rails_helper'

RSpec.describe Vehicles::OdometerPhoto do
  describe '.parse' do
    it 'keeps the mime type and the base64 payload of a jpeg data url' do
      photo = described_class.parse("data:image/jpeg;base64,#{Base64.strict_encode64('jpeg-bytes')}")

      expect(photo.mime_type).to eq('image/jpeg')
      expect(photo.base64).to eq(Base64.strict_encode64('jpeg-bytes'))
    end

    it 'rebuilds the data url sent to the vision model' do
      data_url = "data:image/webp;base64,#{Base64.strict_encode64('webp-bytes')}"

      expect(described_class.parse(data_url).data_url).to eq(data_url)
    end

    it 'treats two photos with the same bytes as the same photo' do
      data_url = "data:image/png;base64,#{Base64.strict_encode64('png-bytes')}"

      expect(described_class.parse(data_url)).to eq(described_class.parse(data_url))
    end

    it 'rejects an image type the vision models do not read' do
      expect(described_class.parse("data:image/gif;base64,#{Base64.strict_encode64('gif-bytes')}")).to be_nil
    end

    it 'rejects a payload that is not base64' do
      expect(described_class.parse('data:image/png;base64,not base64!')).to be_nil
    end

    it 'rejects a base64 payload with broken padding' do
      expect(described_class.parse('data:image/png;base64,abc')).to be_nil
    end

    it 'rejects an empty or missing photo' do
      expect(described_class.parse('')).to be_nil
      expect(described_class.parse(nil)).to be_nil
    end

    it 'accepts a photo at the size limit' do
      data_url = "data:image/png;base64,#{Base64.strict_encode64('x' * described_class::MAX_BYTES)}"

      expect(described_class.parse(data_url)).to be_present
    end

    it 'rejects a photo above the size limit' do
      data_url = "data:image/png;base64,#{Base64.strict_encode64('x' * (described_class::MAX_BYTES + 1))}"

      expect(described_class.parse(data_url)).to be_nil
    end
  end
end
