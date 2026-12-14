require 'rails_helper'

RSpec.describe Notifications::PushDelivery do
  let(:user) { create(:user) }
  let(:notification) { create(:notification, user: user, kind: 'log_reminder', data: { 'date' => '2026-07-14' }) }

  it 'sends the payload to every device of the user and stamps the push' do
    phone = create(:push_subscription, user: user, endpoint: 'https://push.example/phone')
    tablet = create(:push_subscription, user: user, endpoint: 'https://push.example/tablet')
    stub_request(:post, phone.endpoint).to_return(status: 201)
    stub_request(:post, tablet.endpoint).to_return(status: 201)

    described_class.call(notification, badge_count: 1)

    expect(a_request(:post, phone.endpoint).with(headers: { 'Ttl' => '43200' })).to have_been_made
    expect(a_request(:post, tablet.endpoint)).to have_been_made
    expect(notification.reload.pushed_at).to be_present
  end

  it 'logs which notification reached which device' do
    phone = create(:push_subscription, user: user, endpoint: 'https://push.example/phone')
    stub_request(:post, phone.endpoint).to_return(status: 201)
    allow(Rails.logger).to receive(:info)

    described_class.call(notification, badge_count: 1)

    expect(Rails.logger).to have_received(:info).with("[Push] notification #{notification.id} (log_reminder) sent to subscription #{phone.id}")
  end

  it 'removes a subscription the push service reports gone and keeps delivering to the other devices' do
    gone = create(:push_subscription, user: user, endpoint: 'https://push.example/gone')
    alive = create(:push_subscription, user: user, endpoint: 'https://push.example/alive')
    stub_request(:post, gone.endpoint).to_return(status: 410)
    stub_request(:post, alive.endpoint).to_return(status: 201)

    described_class.call(notification, badge_count: 1)

    expect(PushSubscription.exists?(gone.id)).to be(false)
    expect(a_request(:post, alive.endpoint)).to have_been_made
  end

  it 'removes a subscription the push service no longer knows' do
    unknown = create(:push_subscription, user: user, endpoint: 'https://push.example/unknown')
    stub_request(:post, unknown.endpoint).to_return(status: 404)

    described_class.call(notification, badge_count: 1)

    expect(PushSubscription.exists?(unknown.id)).to be(false)
  end

  it 'logs and keeps the subscription on a server error' do
    flaky = create(:push_subscription, user: user, endpoint: 'https://push.example/flaky')
    stub_request(:post, flaky.endpoint).to_return(status: 500)
    allow(Rails.logger).to receive(:error)

    described_class.call(notification, badge_count: 1)

    expect(PushSubscription.exists?(flaky.id)).to be(true)
    expect(Rails.logger).to have_received(:error).with(/\[Push\] subscription #{flaky.id}/)
    expect(notification.reload.pushed_at).to be_present
  end

  it 'does nothing without the VAPID keys' do
    create(:push_subscription, user: user, endpoint: 'https://push.example/phone')
    allow(Notifications::Vapid).to receive(:configured?).and_return(false)

    described_class.call(notification, badge_count: 1)

    expect(notification.reload.pushed_at).to be_nil
  end
end
