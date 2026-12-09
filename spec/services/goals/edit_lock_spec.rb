require 'rails_helper'

RSpec.describe Goals::EditLock do
  let(:user) { create(:user) }
  let(:goal) do
    create(:goal, user: user, kind: 'annual', metric: 'earnings', target_amount: 75_000,
                  period_start: Date.current.beginning_of_year, period_end: Date.current.end_of_year)
  end

  describe '.locked?' do
    it 'leaves a running goal below the target open' do
      expect(described_class.locked?(goal, current: 74_999.99)).to be(false)
    end

    it 'locks a running goal once the current value meets the target' do
      expect(described_class.locked?(goal, current: 75_000)).to be(true)
    end

    it 'locks an ended goal even below the target' do
      ended_goal = build_stubbed(:goal, target_amount: 75_000,
                                        period_start:  Date.current.prev_year.beginning_of_year,
                                        period_end:    Date.current.prev_year.end_of_year)

      expect(described_class.locked?(ended_goal, current: 0)).to be(true)
    end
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
  end
end
