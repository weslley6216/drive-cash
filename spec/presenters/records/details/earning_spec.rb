require 'rails_helper'

RSpec.describe Records::Details::Earning do
  subject(:detail) { described_class.new(earning) }

  let(:earning) do
    build(:earning, platform: 'uber', amount: 175, date: Date.new(2026, 5, 20), trips_count: 5,
                    notes: 'Turno da tarde', created_at: Time.zone.local(2026, 5, 20, 19, 30))
  end

  it 'heads the receipt with the platform, the emerald plus amount and the received status' do
    expect(detail).to have_attributes(label_text: 'Uber', platform: 'uber', amount: 175, sign: '+',
                                      amount_color: 'text-emerald-700', status_key: :received)
  end

  it 'lists the long date, platform, trips and notes' do
    expect(detail.fields).to eq([
                                  { label: 'Data', value: 'Quarta-feira, 20 mai 2026' },
                                  { label: 'Plataforma', value: 'Uber' },
                                  { label: 'Corridas', value: '5' },
                                  { label: 'Observação', value: 'Turno da tarde' }
                                ])
  end

  it 'signs the footer with the creation date and time in Brasília' do
    expect(detail.created_text).to eq('Registrado em 20 mai 2026 às 19:30')
  end

  it 'routes edit and delete to the earning' do
    expect(detail).to have_attributes(record: earning, edit_route: :edit_earning_path, destroy_route: :earning_path)
  end

  context 'without notes' do
    let(:earning) { build(:earning, platform: 'uber', date: Date.new(2026, 5, 20), trips_count: 5, notes: nil) }

    it 'leaves the notes row out' do
      expect(detail.fields.map { |field| field[:label] }).to eq(%w[Data Plataforma Corridas])
    end
  end
end
