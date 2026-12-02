require 'rails_helper'

RSpec.describe Records::Details::Expense do
  subject(:detail) { described_class.new(expense) }

  let(:expense) do
    build(:expense, category: 'maintenance', amount: 1240, paid: true, date: Date.new(2026, 7, 1),
                    vendor: 'Tenda Atacado', description: 'Pneus', installment_series_id: SecureRandom.uuid,
                    installment_number: 2, installment_count: 3, created_at: Time.zone.local(2026, 7, 1, 12, 54))
  end

  it 'heads the receipt with the category, the red minus amount and the paid status' do
    expect(detail).to have_attributes(label_text: 'Manutenção', category: 'maintenance', platform: nil,
                                      amount: 1240, sign: '−', amount_color: 'text-red-700', status_key: :paid)
  end

  it 'lists the long date, vendor, description and the installment position' do
    expect(detail.fields).to eq([
                                  { label: 'Data', value: 'Quarta-feira, 1 jul 2026' },
                                  { label: 'Estabelecimento', value: 'Tenda Atacado' },
                                  { label: 'Descrição', value: 'Pneus' },
                                  { label: 'Parcela', value: '2 de 3' }
                                ])
  end

  it 'signs the footer with the creation date and time in Brasília' do
    expect(detail.created_text).to eq('Registrado em 1 jul 2026 às 12:54')
  end

  it 'routes edit and delete to the expense' do
    expect(detail).to have_attributes(record: expense, edit_route: :edit_expense_path, destroy_route: :expense_path)
  end

  context 'when pending, single and without vendor or description' do
    let(:expense) do
      build(:expense, category: 'meals', paid: false, date: Date.new(2026, 7, 1), vendor: nil, description: ' ',
                      created_at: Time.zone.local(2026, 7, 1, 12, 54))
    end

    it 'marks it pending and shows only the date' do
      expect(detail.status_key).to eq(:pending)
      expect(detail.fields).to eq([{ label: 'Data', value: 'Quarta-feira, 1 jul 2026' }])
    end
  end
end
