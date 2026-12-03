require 'rails_helper'

RSpec.describe Notifications::PushPayload do
  let(:user) { create(:user) }
  let(:maintenance_data) do
    { 'maintenance_id' => 7, 'status' => 'overdue', 'name' => 'Troca de óleo', 'km_until' => -412, 'interval_km' => 5_000 }
  end

  it 'reuses the notification center title and body' do
    notification = create(:notification, user: user, kind: 'maintenance_due', data: maintenance_data)

    payload = described_class.call(notification, badge_count: 1)

    expect(payload).to include(title: 'Manutenção vencida: Troca de óleo', body: 'Passou 412 km do intervalo.')
  end

  it 'opens the notification through the open endpoint and tags it by id' do
    notification = create(:notification, user: user, kind: 'maintenance_due', data: maintenance_data)

    payload = described_class.call(notification, badge_count: 1)

    expect(payload[:url]).to eq("/notifications/#{notification.id}/open")
    expect(payload[:tag]).to eq("notification-#{notification.id}")
  end

  it 'carries the unread count given by the batch for the app badge' do
    notification = create(:notification, user: user, kind: 'maintenance_due', data: maintenance_data)

    expect(described_class.call(notification, badge_count: 3)[:badge_count]).to eq(3)
  end

  it 'offers the inline action of the notification center as a push action' do
    travel_to Date.new(2026, 7, 14)
    notification = create(:notification, user: user, kind: 'log_reminder', data: { 'date' => '2026-07-14' })

    payload = described_class.call(notification, badge_count: 1)

    expect(payload[:actions]).to eq([{ action: 'inline', title: 'Lançar ontem',
                                       url: "/notifications/#{notification.id}/open?via=inline" }])
  end

  it 'offers no action for a kind without an inline action' do
    notification = create(:notification, user: user, kind: 'weekly_summary',
                                         data: { 'week_start' => '2026-11-23', 'profit' => 900.0, 'trips' => 30 })

    expect(described_class.call(notification, badge_count: 1)[:actions]).to eq([])
  end
end
