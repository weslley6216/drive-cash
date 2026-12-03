require 'rails_helper'

RSpec.describe 'Push subscriptions', type: :request do
  let(:user) { create(:user) }
  let(:subscription_params) do
    { subscription: { endpoint: 'https://push.example/abc',
                      keys:     { p256dh: build(:push_subscription).p256dh, auth: 'YXV0aC1zZWNyZXQtMTY' } } }
  end

  it 'redirects to login when unauthenticated' do
    post push_subscription_path, params: subscription_params, as: :json

    expect(response).to redirect_to(new_session_path)
  end

  context 'when authenticated' do
    before { login_as(user) }

    it 'subscribes the current device' do
      expect {
        post push_subscription_path, params: subscription_params, as: :json
      }.to change(user.push_subscriptions, :count).by(1)

      expect(response).to have_http_status(:created)
    end

    it 'rejects a subscription without keys' do
      post push_subscription_path, params: { subscription: { endpoint: 'https://push.example/abc' } }, as: :json

      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'unsubscribes the current device by endpoint' do
      create(:push_subscription, user: user, endpoint: 'https://push.example/abc')

      expect {
        delete push_subscription_path, params: { endpoint: 'https://push.example/abc' }, as: :json
      }.to change(PushSubscription, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it 'keeps the subscription of another user with the same endpoint untouched' do
      create(:push_subscription, endpoint: 'https://push.example/abc')

      expect {
        delete push_subscription_path, params: { endpoint: 'https://push.example/abc' }, as: :json
      }.not_to change(PushSubscription, :count)
    end
  end
end
