require 'rails_helper'

RSpec.describe Notifications::Sweeper do
  let(:user) { create(:user) }
  let(:date) { Date.new(2026, 7, 14) }

  it 'creates a notification for each detected condition' do
    create(:earning, user: user, date: Date.new(2026, 7, 6))
    create(:earning, user: user, date: Date.new(2026, 6, 29))

    created = described_class.new(user: user, date: date).call

    expect(created.map(&:kind)).to contain_exactly('log_reminder', 'weekly_summary')
  end

  it 'does not duplicate a notification already created for the same window' do
    create(:earning, user: user, date: Date.new(2026, 7, 6))
    create(:earning, user: user, date: Date.new(2026, 6, 29))
    described_class.new(user: user, date: date).call

    created = described_class.new(user: user, date: date).call

    expect(created).to be_empty
    expect(user.notifications.count).to eq(2)
  end

  it 'creates a new notification once the dedup window moves on' do
    create(:earning, user: user, date: Date.new(2026, 7, 6))
    create(:earning, user: user, date: Date.new(2026, 6, 29))
    described_class.new(user: user, date: date).call

    described_class.new(user: user, date: date + 1.week).call

    expect(user.notifications.where(kind: 'log_reminder').count).to eq(2)
  end

  it 'ignores an identical notification belonging to another user' do
    create(:earning, user: user, date: Date.new(2026, 7, 6))
    create(:earning, user: user, date: Date.new(2026, 6, 29))
    create(:notification, user: create(:user), kind: 'log_reminder', data: { 'date' => '2026-07-14' })

    created = described_class.new(user: user, date: date).call

    expect(created.map(&:kind)).to include('log_reminder')
  end

  it 'creates nothing when no generator detects a condition' do
    created = described_class.new(user: user, date: date).call

    expect(created).to be_empty
  end

  it 'skips the generator of a disabled kind' do
    create(:earning, user: user, date: Date.new(2026, 7, 6))
    create(:earning, user: user, date: Date.new(2026, 6, 29))
    user.update!(notification_settings: user.notification_settings.with('log_reminder', false))

    created = described_class.new(user: user, date: date).call

    expect(created.map(&:kind)).to eq(['weekly_summary'])
  end

  it 'keeps generating a kind another user disabled' do
    create(:user, notification_preferences: { 'log_reminder' => false })
    create(:earning, user: user, date: Date.new(2026, 7, 6))
    create(:earning, user: user, date: Date.new(2026, 6, 29))

    created = described_class.new(user: user, date: date).call

    expect(created.map(&:kind)).to include('log_reminder')
  end

  it 'notifies a missed goal once when the sweep runs twice' do
    create(:goal, user: user, kind: 'weekly', metric: 'earnings', target_amount: 1_100,
                  period_start: Date.new(2026, 7, 6), period_end: Date.new(2026, 7, 12))
    create(:earning, user: user, date: Date.new(2026, 7, 8), amount: 500)
    described_class.new(user: user, date: Date.new(2026, 7, 13)).call

    described_class.new(user: user, date: Date.new(2026, 7, 13)).call

    expect(user.notifications.where(kind: 'goal_missed').count).to eq(1)
  end

  it 'notifies a reached goal once even after it slips and climbs back over the target' do
    create(:goal, user: user, kind: 'monthly', metric: 'profit', target_amount: 1_000,
                  period_start: Date.new(2026, 7, 1), period_end: Date.new(2026, 7, 31))
    create(:earning, user: user, date: Date.new(2026, 7, 6), amount: 1_000)
    described_class.new(user: user, date: Date.new(2026, 7, 14)).call
    create(:expense, user: user, date: Date.new(2026, 7, 14), amount: 50, paid: true)
    described_class.new(user: user, date: Date.new(2026, 7, 15)).call
    create(:earning, user: user, date: Date.new(2026, 7, 15), amount: 100)

    described_class.new(user: user, date: Date.new(2026, 7, 16)).call

    expect(user.notifications.where(kind: 'goal_reached').count).to eq(1)
  end
end
