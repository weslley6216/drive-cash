require 'rails_helper'

RSpec.describe Records::Details do
  describe '.for' do
    it 'resolves an expense to the expense detail' do
      expect(described_class.for(build(:expense, category: 'maintenance'))).to be_a(Records::Details::Expense)
    end

    it 'resolves an earning to the earning detail' do
      expect(described_class.for(build(:earning))).to be_a(Records::Details::Earning)
    end

    it 'resolves a refueling to the refueling detail' do
      expect(described_class.for(build(:refueling))).to be_a(Records::Details::Refueling)
    end

    it 'resolves a fuel expense with a linked refueling to the detail of that refueling' do
      expense = create(:expense, category: 'fuel')
      refueling = create(:refueling, expense: expense)

      detail = described_class.for(expense.reload)

      expect(detail).to be_a(Records::Details::Refueling)
      expect(detail.record).to eq(refueling)
    end
  end
end
