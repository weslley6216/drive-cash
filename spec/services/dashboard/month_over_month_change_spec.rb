require 'rails_helper'

RSpec.describe Dashboard::MonthOverMonthChange do
  let(:user) { create(:user) }

  describe '.call' do
    context 'when the month is in progress' do
      before do
        create(:earning, user: user, date: '2026-11-02', amount: 100)
        create(:earning, user: user, date: '2026-11-20', amount: 900)
        create(:earning, user: user, date: '2026-12-03', amount: 200)
        create(:expense, user: user, date: '2026-12-04', amount: 50, category: 'fuel', paid: true)
        create(:expense, user: user, date: '2026-12-04', amount: 500, category: 'insurance', paid: false)
      end

      it 'compares the paid profit so far with the same days of the previous month' do
        change = described_class.call(user: user, year: 2026, month: 12, today: Date.new(2026, 12, 5))

        expect(change).to eq(50.0)
      end
    end

    context 'when the month is closed' do
      before do
        create(:earning, user: user, date: '2026-10-31', amount: 100)
        create(:earning, user: user, date: '2026-11-30', amount: 300)
      end

      it 'compares the whole month with the whole previous month' do
        change = described_class.call(user: user, year: 2026, month: 11, today: Date.new(2026, 12, 5))

        expect(change).to eq(200.0)
      end
    end

    context 'when today is past the last day of the previous month' do
      before do
        create(:earning, user: user, date: '2026-02-28', amount: 100)
        create(:earning, user: user, date: '2026-03-30', amount: 200)
      end

      it 'counts the previous month up to its last day' do
        change = described_class.call(user: user, year: 2026, month: 3, today: Date.new(2026, 3, 31))

        expect(change).to eq(100.0)
      end
    end

    context 'when the month is January' do
      before do
        create(:earning, user: user, date: '2026-12-15', amount: 400)
        create(:earning, user: user, date: '2027-01-15', amount: 100)
      end

      it 'compares with December of the previous year' do
        change = described_class.call(user: user, year: 2027, month: 1, today: Date.new(2027, 2, 10))

        expect(change).to eq(-75.0)
      end
    end

    context 'when the same days of the previous month have no profit' do
      before do
        create(:earning, user: user, date: '2026-11-20', amount: 900)
        create(:earning, user: user, date: '2026-12-03', amount: 200)
      end

      it 'returns nil' do
        change = described_class.call(user: user, year: 2026, month: 12, today: Date.new(2026, 12, 5))

        expect(change).to be_nil
      end
    end
  end
end
