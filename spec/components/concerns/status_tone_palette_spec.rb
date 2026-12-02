require 'rails_helper'

RSpec.describe StatusTonePalette do
  let(:palette) { Class.new { include StatusTonePalette }.new }

  it 'maps the paid, received and earning statuses to the emerald tone' do
    expect(palette.status_tone(:paid)).to eq('text-emerald-700 bg-emerald-50 border-emerald-200')
    expect(palette.status_tone(:received)).to eq('text-emerald-700 bg-emerald-50 border-emerald-200')
    expect(palette.status_tone(:earning)).to eq('text-emerald-700 bg-emerald-50 border-emerald-200')
  end

  it 'maps the pending status to the amber tone' do
    expect(palette.status_tone(:pending)).to eq('text-amber-700 bg-amber-100 border-amber-200')
  end
end
