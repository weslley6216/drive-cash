require 'rails_helper'

RSpec.describe NotificationsEventJob do
  let(:user) { create(:user) }

  before do
    create(:goal, user: user, kind: 'weekly', metric: 'earnings', target_amount: 100,
                  period_start: Date.new(2026, 7, 13), period_end: Date.new(2026, 7, 19))
    create(:earning, user: user, date: Date.new(2026, 7, 15), amount: 200)
    allow(Notifications::PushDelivery).to receive(:call)
  end

  it 'delivers a notification born from the save' do
    travel_to Time.zone.local(2026, 7, 15, 10, 0)

    described_class.perform_now(user.id)

    expect(Notifications::PushDelivery).to have_received(:call).with(user.notifications.find_by!(kind: 'goal_reached'))
  end

  it 'holds the push during quiet hours and leaves it for the 6am sweep' do
    travel_to Time.zone.local(2026, 7, 15, 23, 0)

    described_class.perform_now(user.id)

    expect(Notifications::PushDelivery).not_to have_received(:call)
    expect(user.notifications.find_by!(kind: 'goal_reached').pushed_at).to be_nil
  end

  it 'runs only the event generators' do
    create(:earning, user: user, date: Date.new(2026, 7, 6))
    create(:earning, user: user, date: Date.new(2026, 6, 29))
    travel_to Time.zone.local(2026, 7, 14, 10, 0)

    described_class.perform_now(user.id)

    expect(user.notifications.pluck(:kind)).not_to include('log_reminder', 'weekly_summary')
    expect(user.notifications.pluck(:kind)).to include('goal_reached')
  end

  it 'ignores a user that no longer exists' do
    expect { described_class.perform_now(0) }.not_to raise_error
  end
end
