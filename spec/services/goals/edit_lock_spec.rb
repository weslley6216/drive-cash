require 'rails_helper'

RSpec.describe Goals::EditLock do
  let(:user) { create(:user) }
  let(:goal) do
    create(:goal, user: user, kind: 'annual', metric: 'earnings', target_amount: 75_000,
                  period_start: Date.current.beginning_of_year, period_end: Date.current.end_of_year)
  end

  describe '.call' do
    it 'leaves the goal open while the earnings in its period stay below the target' do
      create(:earning, user: user, amount: 74_000, date: Date.current)

      expect(described_class.call(goal)).to be(false)
    end

    it 'locks the goal when the earnings in its period reach the target' do
      create(:earning, user: user, amount: 75_440.60, date: Date.current)

      expect(described_class.call(goal)).to be(true)
    end

    context 'with a profit goal' do
      let(:goal) do
        create(:goal, user: user, kind: 'annual', metric: 'profit', target_amount: 75_000,
                      period_start: Date.current.beginning_of_year, period_end: Date.current.end_of_year)
      end

      it 'keeps the goal locked after the result slips back below the target' do
        create(:earning, user: user, amount: 75_440.60, date: Date.current.beginning_of_year)
        create(:expense, user: user, amount: 1_000, date: Date.current.beginning_of_year + 1, paid: true)

        expect(described_class.call(goal)).to be(true)
      end
    end
  end
end
