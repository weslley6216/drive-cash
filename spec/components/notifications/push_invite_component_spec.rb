require 'rails_helper'

RSpec.describe Notifications::PushInviteComponent, type: :component do
  it 'renders the invite hidden until the device decides to show it' do
    html = view_context.render(described_class.new)

    expect(html).to include(I18n.t('notifications.push.invite.title'))
    expect(html).to include(I18n.t('notifications.push.invite.subtitle'))
    expect(html).to include('data-controller="push-invite push-subscription"')
    expect(html).to include('hidden')
  end

  it 'wires Ativar to the permission flow and Agora não to the dismissal' do
    html = view_context.render(described_class.new)

    expect(html).to include('click->push-subscription#enable')
    expect(html).to include('click->push-invite#dismiss')
  end

  it 'renders nothing without the VAPID keys' do
    allow(Notifications::Vapid).to receive(:configured?).and_return(false)

    expect(view_context.render(described_class.new)).to eq('')
  end
end
