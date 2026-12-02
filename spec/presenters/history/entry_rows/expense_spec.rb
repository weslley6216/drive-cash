require 'rails_helper'

RSpec.describe History::EntryRows::Expense do
  describe '#description_text' do
    subject(:text) { described_class.new(expense).description_text }

    let(:expense) { build(:expense, vendor: 'Tenda Atacado', description: 'Pneus') }

    it 'joins vendor and description with a middle dot' do
      expect(text).to eq('Tenda Atacado · Pneus')
    end

    context 'with only the vendor' do
      let(:expense) { build(:expense, vendor: 'Posto Shell', description: '  ') }

      it 'shows the vendor without a separator' do
        expect(text).to eq('Posto Shell')
      end
    end

    context 'with only the description' do
      let(:expense) { build(:expense, vendor: nil, description: 'Lanche') }

      it 'shows the description without a separator' do
        expect(text).to eq('Lanche')
      end
    end

    context 'with neither' do
      let(:expense) { build(:expense, vendor: '', description: '   ') }

      it 'is empty' do
        expect(text).to eq('')
      end
    end
  end
end
