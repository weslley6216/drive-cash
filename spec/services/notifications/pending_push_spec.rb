require 'rails_helper'

RSpec.describe Notifications::PendingPush do
  let(:user) { create(:user) }

  before do
    travel_to Time.zone.local(2026, 12, 3, 6, 0)
    allow(Notifications::PushDelivery).to receive(:call)
  end

  it 'delivers every visible notification not yet pushed from the last 24 hours, read or not' do
    unread = create(:notification, user: user, created_at: 2.hours.ago)
    read = create(:notification, user: user, created_at: 20.hours.ago, read_at: 1.hour.ago)
    create(:notification, user: user, created_at: 25.hours.ago)
    create(:notification, user: user, created_at: 1.hour.ago, pushed_at: 30.minutes.ago)
    create(:notification, user: user, created_at: 1.hour.ago, dismissed_at: 10.minutes.ago)
    create(:notification, user: create(:user), created_at: 1.hour.ago)

    described_class.new(user: user).call

    expect(Notifications::PushDelivery).to have_received(:call).with(unread)
    expect(Notifications::PushDelivery).to have_received(:call).with(read)
    expect(Notifications::PushDelivery).to have_received(:call).twice
  end

  it 'delivers what was born during the night' do
    night = create(:notification, user: user, created_at: Time.zone.local(2026, 12, 2, 23, 30))

    described_class.new(user: user).call

    expect(Notifications::PushDelivery).to have_received(:call).with(night)
  end

  it 'skips a kind the user turned off' do
    create(:notification, user: user, kind: 'log_reminder', created_at: 1.hour.ago)
    user.update!(notification_preferences: { 'log_reminder' => false })

    described_class.new(user: user).call

    expect(Notifications::PushDelivery).not_to have_received(:call)
  end
end
