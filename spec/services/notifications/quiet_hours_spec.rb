require 'rails_helper'

RSpec.describe Notifications::QuietHours do
  it 'is quiet from 22h' do
    expect(described_class.quiet?(Time.zone.local(2026, 12, 3, 22, 0))).to be(true)
  end

  it 'is quiet until just before 6h' do
    expect(described_class.quiet?(Time.zone.local(2026, 12, 3, 5, 59))).to be(true)
  end

  it 'is awake at 6h' do
    expect(described_class.quiet?(Time.zone.local(2026, 12, 3, 6, 0))).to be(false)
  end

  it 'is awake just before 22h' do
    expect(described_class.quiet?(Time.zone.local(2026, 12, 3, 21, 59))).to be(false)
  end

  it 'reads the Brasília clock when given a UTC time' do
    expect(described_class.quiet?(Time.utc(2026, 12, 4, 1, 30))).to be(true)
  end

  it 'defaults to the current time' do
    travel_to Time.zone.local(2026, 12, 3, 23, 0) do
      expect(described_class.quiet?).to be(true)
    end
  end
end
