require 'rails_helper'

RSpec.describe Notifications::Vapid do
  it 'reads the key pair and subject from the environment' do
    expect(described_class.keys).to eq(
      subject:     'mailto:push@drivecash.test',
      public_key:  ENV.fetch('VAPID_PUBLIC_KEY'),
      private_key: ENV.fetch('VAPID_PRIVATE_KEY')
    )
  end

  it 'is configured when every key is present' do
    expect(described_class.configured?).to be(true)
  end

  it 'is not configured when a key is missing' do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('VAPID_PRIVATE_KEY', nil).and_return(nil)

    expect(described_class.configured?).to be(false)
  end
end
