require 'rails_helper'

RSpec.describe Goals::FirstHit do
  let(:user) { create(:user) }
  let(:metric) { 'profit' }
  let(:goal) do
    create(:goal, user: user, kind: 'monthly', metric: metric, target_amount: 1_000,
                  period_start: Date.new(2026, 6, 1), period_end: Date.new(2026, 6, 30))
  end
  let(:totals) { Goals::DailyTotals.for_goals(user: user, goals: [goal]) }
  let(:day) { described_class.new(goal: goal, totals: totals).day }

  it 'dates the first day the running result reaches the target' do
    create(:earning, user: user, date: Date.new(2026, 6, 3), amount: 600)
    create(:earning, user: user, date: Date.new(2026, 6, 9), amount: 400)
    create(:earning, user: user, date: Date.new(2026, 6, 12), amount: 300)

    expect(day).to eq(Date.new(2026, 6, 9))
  end

  it 'keeps the first hit day after a later expense drops the result below the target' do
    create(:earning, user: user, date: Date.new(2026, 6, 9), amount: 1_004.05)
    create(:expense, user: user, date: Date.new(2026, 6, 10), amount: 44.85, paid: true)

    expect(day).to eq(Date.new(2026, 6, 9))
  end

  it 'returns nil while the running result never reaches the target' do
    create(:earning, user: user, date: Date.new(2026, 6, 9), amount: 999.99)

    expect(day).to be_nil
  end

  it 'does not count a hit undone by an expense on the same day' do
    create(:earning, user: user, date: Date.new(2026, 6, 9), amount: 1_010)
    create(:expense, user: user, date: Date.new(2026, 6, 9), amount: 20, paid: true)

    expect(day).to be_nil
  end

  it 'ignores unpaid expenses' do
    create(:earning, user: user, date: Date.new(2026, 6, 9), amount: 1_000)
    create(:expense, user: user, date: Date.new(2026, 6, 9), amount: 500, paid: false)

    expect(day).to eq(Date.new(2026, 6, 9))
  end

  context 'with an earnings goal' do
    let(:metric) { 'earnings' }

    it 'counts gross earnings and ignores expenses' do
      create(:earning, user: user, date: Date.new(2026, 6, 9), amount: 1_000)
      create(:expense, user: user, date: Date.new(2026, 6, 9), amount: 500, paid: true)

      expect(day).to eq(Date.new(2026, 6, 9))
    end
  end
end
