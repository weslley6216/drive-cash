require 'rails_helper'

RSpec.describe PushSubscriptions::Registrar do
  let(:user) { create(:user) }
  let(:keys) { { p256dh: build(:push_subscription).p256dh, auth: 'YXV0aC1zZWNyZXQtMTY' } }

  it 'saves a new subscription for the user with the device user agent' do
    saved = described_class.call(user: user, endpoint: 'https://push.example/abc', keys: keys, user_agent: 'iPhone Safari')

    expect(saved).to be(true)
    expect(user.push_subscriptions.sole).to have_attributes(endpoint: 'https://push.example/abc', user_agent: 'iPhone Safari')
  end

  it 'moves an existing endpoint to the user who subscribed last' do
    previous = create(:push_subscription, endpoint: 'https://push.example/abc')

    described_class.call(user: user, endpoint: 'https://push.example/abc', keys: keys, user_agent: 'Android Chrome')

    expect(previous.reload.user).to eq(user)
    expect(PushSubscription.count).to eq(1)
  end

  it 'refuses a subscription without keys' do
    saved = described_class.call(user: user, endpoint: 'https://push.example/abc', keys: {}, user_agent: nil)

    expect(saved).to be(false)
    expect(PushSubscription.count).to eq(0)
  end
end
