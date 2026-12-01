require 'rails_helper'

RSpec.describe Notifications::RowComponent, type: :component do
  let(:user) { create(:user) }

  it 'highlights an unread row with a blue tint, bold title and a dot' do
    notification = create(:notification, user: user, kind: 'tank_low', data: { 'status' => 'negative' })

    html = view_context.render(described_class.new(row: Notifications::Presenters.present(notification), bucket: :today))

    expect(html).to include('bg-blue-50/40')
    expect(html).to include('font-bold')
    expect(html).to include('w-2 h-2 rounded-full bg-blue-600')
  end

  it 'renders a read row without the tint, dot or bold title' do
    notification = create(:notification, user: user, kind: 'tank_low',
                                         data: { 'status' => 'negative' }, read_at: Time.current)

    html = view_context.render(described_class.new(row: Notifications::Presenters.present(notification), bucket: :today))

    expect(html).not_to include('bg-blue-50/40')
    expect(html).not_to include('w-2 h-2 rounded-full bg-blue-600')
    expect(html).to include('font-medium')
  end

  it 'paints the icon tile with the palette of the notification kind' do
    notification = create(:notification, user: user, kind: 'tank_low', data: { 'status' => 'negative' })

    html = view_context.render(described_class.new(row: Notifications::Presenters.present(notification), bucket: :today))

    expect(html).to include('bg-red-50')
    expect(html).to include('text-red-600')
  end

  it 'links the whole row to open with a patch method' do
    notification = create(:notification, user: user)

    html = view_context.render(described_class.new(row: Notifications::Presenters.present(notification), bucket: :today))

    expect(html).to include("href=\"/notifications/#{notification.id}/open\"")
    expect(html).to include('data-turbo-method="patch"')
    expect(html).to include('data-turbo-frame="_top"')
  end

  it 'targets the modal frame for tank_low' do
    notification = create(:notification, user: user, kind: 'tank_low', data: { 'status' => 'negative' })

    html = view_context.render(described_class.new(row: Notifications::Presenters.present(notification), bucket: :today))

    expect(html).to include('data-turbo-frame="modal"')
  end

  it 'renders the inline action for maintenance_due and tank_low' do
    maintenance_due = create(:notification, user: user, kind: 'maintenance_due',
                                            data: { 'maintenance_id' => 1, 'status' => 'overdue',
                                                    'category' => 'oil_change', 'km_until' => -412,
                                                    'interval_km' => 5_000 })
    tank_low = create(:notification, user: user, kind: 'tank_low', data: { 'status' => 'negative' })

    maintenance_html = view_context.render(described_class.new(row: Notifications::Presenters.present(maintenance_due), bucket: :today))
    tank_html = view_context.render(described_class.new(row: Notifications::Presenters.present(tank_low), bucket: :today))

    expect(maintenance_html).to include('Marcar como feita').and include('via=inline')
    expect(tank_html).to include('Abastecer').and include('via=inline')
  end

  it 'renders no inline action for goal_reached' do
    notification = create(:notification, user: user, kind: 'goal_reached',
                                         data: { 'goal_id' => 1, 'period_start' => '2026-07-01', 'kind' => 'monthly',
                                                 'metric' => 'profit', 'target' => 1_000.0, 'current' => 1_200.0 })

    html = view_context.render(described_class.new(row: Notifications::Presenters.present(notification), bucket: :today))

    expect(html).not_to include('via=inline')
  end

  it 'renders the remove action in the ⋯ menu' do
    notification = create(:notification, user: user)

    html = view_context.render(described_class.new(row: Notifications::Presenters.present(notification), bucket: :today))

    expect(html).to include("action=\"/notifications/#{notification.id}\"")
    expect(html).to include('name="_method" value="delete"')
    expect(html).to include(I18n.t('notifications.menu.remove'))
  end

  it 'offers to mute the notification kind from the menu' do
    notification = create(:notification, user: user, kind: 'tank_low', data: { 'status' => 'negative' })

    html = view_context.render(described_class.new(row: Notifications::Presenters.present(notification), bucket: :today))

    expect(html).to include(I18n.t('notifications.menu.mute'))
    expect(html).to include('action="/notification_preferences"')
    expect(html).to include('name="kind" value="tank_low"')
    expect(html).to include('name="enabled" value="false"')
  end

  it 'shows no destination label' do
    notification = create(:notification, user: user, kind: 'tank_low', data: { 'status' => 'negative' })

    html = view_context.render(described_class.new(row: Notifications::Presenters.present(notification), bucket: :today))

    expect(html).not_to include('Ver ')
    expect(html).to include('Tanque no vermelho')
  end

  it 'formats the timestamp as a clock time in the today bucket' do
    notification = create(:notification, user: user, created_at: Time.zone.local(2026, 7, 14, 9, 12))

    html = view_context.render(described_class.new(row: Notifications::Presenters.present(notification), bucket: :today))

    expect(html).to include('09:12')
  end

  it 'formats the timestamp as the weekday alone in the week bucket' do
    notification = create(:notification, user: user, created_at: Time.zone.local(2026, 7, 8, 18, 5))

    html = view_context.render(described_class.new(row: Notifications::Presenters.present(notification), bucket: :week))

    expect(html).to include('qua')
    expect(html).not_to include('18:05')
  end

  it 'formats the timestamp as day and short month in the earlier bucket' do
    notification = create(:notification, user: user, created_at: Time.zone.local(2026, 7, 4, 8, 0))

    html = view_context.render(described_class.new(row: Notifications::Presenters.present(notification), bucket: :earlier))

    expect(html).to include('04/jul')
  end

  it 'draws a bottom border on every row but the last' do
    notification = create(:notification, user: user)

    row = Notifications::Presenters.present(notification)

    middle_html = view_context.render(described_class.new(row: row, bucket: :today))
    last_html = view_context.render(described_class.new(row: row, bucket: :today, last: true))

    expect(middle_html).to include('border-b border-slate-100')
    expect(last_html).not_to include('border-b border-slate-100')
  end
end
