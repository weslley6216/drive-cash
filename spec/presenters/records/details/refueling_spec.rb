require 'rails_helper'

RSpec.describe Records::Details::Refueling do
  subject(:detail) { described_class.new(refueling) }

  let(:refueling) do
    build(:refueling, date: Date.new(2026, 6, 7), vendor: 'Posto Orense', odometer_km: 160_928, liters: 44.1,
                      price_per_liter: 5.89, total_amount: 260, full_tank: true, created_at: Time.zone.local(2026, 6, 7, 8, 12))
  end

  it 'heads the receipt as a paid refueling with the fuel icon and the red minus amount' do
    expect(detail).to have_attributes(label_text: 'Abastecimento', category: 'fuel', platform: nil, amount: 260,
                                      sign: '−', amount_color: 'text-red-700', status_key: :paid)
  end

  it 'lists the long date, station, odometer, liters, price per liter and tank' do
    expect(detail.fields).to eq([
                                  { label: 'Data', value: 'Domingo, 7 jun 2026' },
                                  { label: 'Posto', value: 'Posto Orense' },
                                  { label: 'Km do odômetro', value: '160.928 km' },
                                  { label: 'Litros', value: '44,1 L' },
                                  { label: 'Preço/L', value: "R$\u00A05,89" },
                                  { label: 'Tanque', value: 'Cheio' }
                                ])
  end

  it 'signs the footer with the creation date and time in Brasília' do
    expect(detail.created_text).to eq('Registrado em 7 jun 2026 às 08:12')
  end

  it 'routes edit and delete to the refueling' do
    expect(detail).to have_attributes(record: refueling, edit_route: :edit_refueling_path, destroy_route: :refueling_path)
  end

  context 'partial, without vendor, km or liters' do
    let(:refueling) do
      build(:refueling, date: Date.new(2026, 6, 7), vendor: nil, odometer_km: nil, liters: nil, price_per_liter: nil, full_tank: false)
    end

    it 'shows only the date and the partial tank' do
      expect(detail.fields).to eq([
                                    { label: 'Data', value: 'Domingo, 7 jun 2026' },
                                    { label: 'Tanque', value: 'Parcial' }
                                  ])
    end
  end
end
