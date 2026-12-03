require 'rails_helper'

RSpec.describe Notifications::PushDeviceCardComponent, type: :component do
  it 'renders the title, description and the toggle wired to the push controller' do
    html = view_context.render(described_class.new)

    expect(html).to include(I18n.t('notifications.push.card.title'))
    expect(html).to include(I18n.t('notifications.push.card.description'))
    expect(html).to include('data-controller="push-subscription"')
    expect(html).to include('change->push-subscription#toggle')
  end

  it 'passes the VAPID public key and the subscription endpoint to the controller' do
    html = view_context.render(described_class.new)

    expect(html).to include(%(data-push-subscription-vapid-key-value="#{ENV.fetch('VAPID_PUBLIC_KEY')}"))
    expect(html).to include('data-push-subscription-url-value="/push_subscription"')
  end

  it 'carries the hint of every state the device can be in' do
    html = view_context.render(described_class.new)

    expect(html).to include(I18n.t('notifications.push.card.states.blocked'))
    expect(html).to include(I18n.t('notifications.push.card.states.unsupported'))
    expect(html).to include(I18n.t('notifications.push.card.states.ios_install'))
  end

  it 'renders nothing without the VAPID keys' do
    allow(Notifications::Vapid).to receive(:configured?).and_return(false)

    expect(view_context.render(described_class.new)).to eq('')
  end
end
