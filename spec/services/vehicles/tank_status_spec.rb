require 'rails_helper'

RSpec.describe Vehicles::TankStatus do
  it 'returns ok above 25 percent' do
    expect(described_class.for(BigDecimal('107.19'), BigDecimal('263.73'))).to eq(:ok)
  end

  it 'returns ok on a full tank' do
    expect(described_class.for(260, 260)).to eq(:ok)
  end

  it 'returns low at exactly 25 percent' do
    expect(described_class.for(65, 260)).to eq(:low)
  end

  it 'returns low below 25 percent' do
    expect(described_class.for(30, 260)).to eq(:low)
  end

  it 'returns empty when balance is zero' do
    expect(described_class.for(0, 260)).to eq(:empty)
  end

  it 'returns negative when balance is below zero' do
    expect(described_class.for(-15, 260)).to eq(:negative)
  end

  it 'treats a positive balance without a full tank as low' do
    expect(described_class.for(50, nil)).to eq(:low)
  end
end
