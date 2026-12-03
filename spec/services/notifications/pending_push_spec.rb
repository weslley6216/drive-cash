require 'rails_helper'

RSpec.describe Notifications::PendingPush do
  let(:user) { create(:user) }

  before do
    travel_to Time.zone.local(2026, 12, 3, 6, 0)
    allow(Notifications::PushDelivery).to receive(:call)
  end

  it 'delivers every visible unread notification not yet pushed from the last 24 hours' do
    recent = create(:notification, user: user, created_at: 2.hours.ago)
    older = create(:notification, user: user, created_at: 20.hours.ago)
    create(:notification, user: user, created_at: 25.hours.ago)
    create(:notification, user: user, created_at: 1.hour.ago, pushed_at: 30.minutes.ago)
    create(:notification, user: user, created_at: 1.hour.ago, dismissed_at: 10.minutes.ago)
    create(:notification, user: create(:user), created_at: 1.hour.ago)

    described_class.new(user: user).call

    expect(Notifications::PushDelivery).to have_received(:call).with(recent, badge_count: 4)
    expect(Notifications::PushDelivery).to have_received(:call).with(older, badge_count: 4)
    expect(Notifications::PushDelivery).to have_received(:call).twice
  end

  it 'skips a notification the user already read in the notification center' do
    create(:notification, user: user, created_at: 2.hours.ago, read_at: 1.hour.ago)

    described_class.new(user: user).call

    expect(Notifications::PushDelivery).not_to have_received(:call)
  end

  it 'delivers the weekly summary and the missed goal born from the clock' do
    summary = create(:notification, user: user, kind: 'weekly_summary', created_at: 1.hour.ago,
                                    data: { 'week_start' => '2026-11-23', 'profit' => 900.0, 'trips' => 30 })
    missed = create(:notification, user: user, kind: 'goal_missed', created_at: 1.hour.ago,
                                   data: { 'goal_id' => 1, 'period_start' => '2026-11-23', 'kind' => 'weekly',
                                           'metric' => 'profit', 'target' => 1_100.0, 'current' => 990.0 })

    described_class.new(user: user).call

    expect(Notifications::PushDelivery).to have_received(:call).with(summary, badge_count: 2)
    expect(Notifications::PushDelivery).to have_received(:call).with(missed, badge_count: 2)
  end

  it 'counts the unread notifications once for the whole batch' do
    create(:notification, user: user, created_at: 2.hours.ago)
    create(:notification, user: user, created_at: 1.hour.ago)
    allow(user).to receive(:unread_notifications_count).and_call_original

    described_class.new(user: user).call

    expect(user).to have_received(:unread_notifications_count).once
  end

  it 'never pushes a notification born from a save' do
    create(:notification, user: user, kind: 'tank_low', created_at: 1.hour.ago,
                          data: { 'status' => 'negative', 'balance' => -3.0, 'last_fill_id' => 1 })

    described_class.new(user: user).call

    expect(Notifications::PushDelivery).not_to have_received(:call)
  end

  it 'skips a kind the user turned off' do
    create(:notification, user: user, kind: 'log_reminder', created_at: 1.hour.ago)
    user.update!(notification_preferences: { 'log_reminder' => false })

    described_class.new(user: user).call

    expect(Notifications::PushDelivery).not_to have_received(:call)
  end
end
