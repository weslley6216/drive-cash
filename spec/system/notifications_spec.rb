require 'rails_helper'

RSpec.describe 'Notifications', type: :system, js: true do
  let(:current_user) { create(:user) }

  before do
    travel_to Time.zone.local(2026, 11, 11, 10, 0)

    @vehicle = create(:vehicle, user: current_user, odometer_km: 160_928)
    @oil = create(:maintenance, vehicle: @vehicle, category: 'oil_change', last_done_km: 160_928, interval_km: 5_000)

    login_as(current_user)
  end

  it 'opens the empty day in the history from a log reminder on a phone' do
    notification = create(:notification, user: current_user, kind: 'log_reminder', data: { 'date' => '2026-11-11' })

    visit notifications_path
    click_on I18n.t('notifications.kinds.log_reminder.title')

    expect(page).to have_css('#day-2026-11-10.ring-amber-400')
    expect(page).to have_current_path('/history?focus_day=2026-11-10')
    expect(page).to have_text(I18n.t('history.index.gap_day.title'))
    expect(page).to fit_the_phone_width
    expect(notification.reload.read_at).to be_present
  end

  it 'logs the empty day inline from a log reminder on a phone' do
    create(:notification, user: current_user, kind: 'log_reminder', data: { 'date' => '2026-11-11' })

    visit notifications_path
    expect(page).to fit_the_phone_width

    click_on I18n.t('common.log_day.yesterday')

    expect(page).to have_current_path('/records/new?date=2026-11-10')
    expect(page).to have_field('record[date]', with: '2026-11-10', visible: :all)
    expect(page).to have_text('10 nov 2026')
  end

  it 'keeps the notifications header still while the list scrolls on a phone' do
    (1..6).each do |day|
      create(:notification, user: current_user, kind: 'log_reminder', data: { 'date' => Date.new(2026, 11, day).to_s })
    end
    emulate_short_phone

    visit notifications_path

    expect(find('h1', text: I18n.t('notifications.index.title'))).to stay_pinned_while_the_content_scrolls
    expect(page).to fit_the_phone_width
  end

  it 'goes back home from the notifications opened by the home bell on a phone' do
    visit root_path
    click_on I18n.t('notifications.index.title')

    expect(page).to have_current_path(notifications_path, ignore_query: true)

    click_on I18n.t('notifications.index.back')

    expect(page).to have_current_path(root_path)
    expect(page).to fit_the_phone_width
  end

  it 'goes back to Mais from the notifications opened by Mais on a phone' do
    visit account_path
    click_on I18n.t('account.items.notifications.label')

    expect(page).to have_current_path(notifications_path)

    click_on I18n.t('notifications.index.back')

    expect(page).to have_current_path(account_path)
  end

  it 'lines the notification cards and the mark-all action up with the 20px prototype gutter on a phone' do
    create(:notification, user: current_user, kind: 'log_reminder', data: { 'date' => '2026-11-10' })

    visit notifications_path

    card = find('#screen-content .rounded-xl', match: :first)
    mark_all = find('#screen-header').find_button(I18n.t('notifications.index.read_all'))

    expect(box(card)['x'].round).to eq(20)
    expect(box(mark_all)['right'].round).to eq(370)
    expect(page).to fit_the_phone_width
  end

  it 'highlights the maintenance from a maintenance_due notification on a phone' do
    @oil.update!(last_done_km: 155_600)

    visit notifications_path
    click_on I18n.t('notifications.kinds.maintenance_due.title_overdue', item: 'Troca de óleo')

    expect(page).to have_current_path(vehicle_path)
    expect(page).to have_css("#maintenance_#{@oil.id}.ring-amber-400")
    expect(page).to have_no_css("#maintenance_#{@oil.id}.ring-amber-400", wait: 3)
  end

  it 'opens the vehicle with the tank card highlighted from a tank_low notification on a phone' do
    create(:notification, user: current_user, kind: 'tank_low', data: { 'status' => 'negative' })

    visit notifications_path
    click_on I18n.t('notifications.kinds.tank_low.title')

    expect(page).to have_current_path(vehicle_path)
    expect(page).to have_css('#vehicle_tank.ring-amber-400')
    expect(page).to fit_the_phone_width
  end

  it 'marks a maintenance done inline without leaving the center on a phone' do
    @oil.update!(last_done_km: 155_600)

    visit notifications_path
    click_on I18n.t('notifications.actions.mark_done')

    expect(page).to have_text(I18n.t('maintenances.mark_done.title', item: 'Troca de óleo'))

    click_on I18n.t('maintenances.mark_done.buttons.save')

    expect(page).to have_text(I18n.t('maintenances.mark_done.toast', item: 'Troca de óleo', km: '160.928', count: 1))
    expect(@oil.reload.last_done_km).to eq(160_928)
    expect(page).to fit_the_phone_width
  end

  it 'removes a notification from the ⋯ menu on a phone' do
    notification = create(:notification, user: current_user, kind: 'log_reminder', data: { 'date' => '2026-11-11' })

    visit notifications_path
    click_on I18n.t('notifications.menu.label')
    click_on I18n.t('notifications.menu.remove')

    expect(page).to have_no_text(I18n.t('notifications.kinds.log_reminder.title'))
    expect(notification.reload.dismissed_at).to be_present
  end

  it 'refreshes the bell badge after going back on a phone' do
    goal = create(:goal, user: current_user, kind: 'monthly', metric: 'earnings', target_amount: 1_000,
                         period_start: Date.new(2026, 10, 1), period_end: Date.new(2026, 10, 31))
    create(:earning, user: current_user, date: Date.new(2026, 10, 10), amount: 1_200)
    create(:notification, user: current_user, kind: 'goal_reached',
                          data: { 'goal_id' => goal.id, 'period_start' => '2026-10-01', 'kind' => 'monthly',
                                  'metric' => 'earnings', 'target' => 1_000.0, 'current' => 1_200.0 })
    create(:notification, user: current_user, kind: 'weekly_summary',
                          data: { 'week_start' => '2026-11-02', 'profit' => 500.0, 'trips' => 10 })

    visit root_path
    expect(find(:link, I18n.t('notifications.index.title'))).to have_text('2')

    click_on I18n.t('notifications.index.title')
    click_on I18n.t('notifications.kinds.goal_reached.title.monthly')
    expect(page).to have_current_path(goal_outcome_path(goal, '2026-10-01'))
    page.go_back
    page.go_back

    expect(page).to have_current_path(root_path)
    expect(find(:link, I18n.t('notifications.index.title'))).to have_text('1')
  end

  it 'mutes a kind from the ⋯ menu and undoes it on a phone' do
    create(:notification, user: current_user, kind: 'log_reminder', data: { 'date' => '2026-11-11' })

    visit notifications_path
    click_on I18n.t('notifications.menu.label')
    click_on I18n.t('notifications.menu.mute')

    expect(page).to have_text(I18n.t('notifications.muted.toast', kind: I18n.t('notifications.preferences.kinds.log_reminder.title')))
    expect(page).to have_no_text(I18n.t('notifications.kinds.log_reminder.title'))

    click_on I18n.t('notifications.muted.undo')

    expect(page).to have_text(I18n.t('notifications.kinds.log_reminder.title'))
    expect(page).to fit_the_phone_width
  end

  it 'opens the preferences from the ⚙ on a desktop screen' do
    emulate_desktop_screen

    visit notifications_path
    click_on I18n.t('notifications.index.preferences')

    expect(page).to have_current_path(edit_notification_preferences_path, ignore_query: true)
  end

  it 'shows the active bell without the badge next to the mark-all action and the preferences on a desktop screen' do
    create(:notification, user: current_user, kind: 'log_reminder', data: { 'date' => '2026-11-10' })
    emulate_desktop_screen

    visit notifications_path

    topbar = find('header', text: I18n.t('notifications.index.title'))
    bell = topbar.find('a[href="/notifications"]')

    expect(topbar).to have_button(I18n.t('notifications.index.read_all'))
    expect(topbar).to have_link(I18n.t('notifications.index.preferences'))
    expect(bell[:'aria-current']).to eq('page')
    expect(bell[:'aria-label']).to start_with('Notificações, ')
    expect(bell).to have_no_css('span.bg-red-500')
    expect(bell.evaluate_script('getComputedStyle(this).backgroundColor')).to eq('rgb(239, 246, 255)')
    expect(bell.evaluate_script('this.previousElementSibling.className')).to eq('w-px h-6 bg-slate-200')
  end

  it 'opens the refueling form over the center on a desktop screen' do
    emulate_desktop_screen
    create(:refueling, vehicle: @vehicle, full_tank: true, vendor: 'Posto Orense', date: Date.current - 1)
    create(:notification, user: current_user, kind: 'tank_low', data: { 'status' => 'negative' })

    visit notifications_path
    click_on I18n.t('notifications.actions.refuel')

    expect(page).to have_text(I18n.t('refuelings.form.title_new'))
    expect(page).to have_field('refueling[vendor]', with: 'Posto Orense')
    expect(page).to have_field('refueling[odometer_km]', with: '160928', type: 'hidden')
    expect(page).to have_text(I18n.t('notifications.index.title'))
  end

  it 'shows the empty state centered with nothing to mark or clear on a phone' do
    visit notifications_path

    title = find('h2', text: I18n.t('notifications.index.empty.title'))

    expect(box(title)['height']).to be < 30
    expect(box(title)['top']).to be > 380
    expect(page).to have_text(I18n.t('notifications.index.empty.description'))
    expect(page).to have_no_button(I18n.t('notifications.index.read_all'))
    expect(page).to have_no_button(I18n.t('notifications.index.clear_all'))
    expect(page).to fit_the_phone_width
  end

  it 'marks all as read and then clears the center on a phone' do
    create(:notification, user: current_user, kind: 'log_reminder', data: { 'date' => '2026-11-11' })

    visit notifications_path
    click_on I18n.t('notifications.index.read_all')

    expect(page).to have_button(I18n.t('notifications.index.clear_all'))
    expect(page).to fit_the_phone_width

    click_on I18n.t('notifications.index.clear_all')

    expect(page).to have_text(I18n.t('notifications.index.empty.title'))
    expect(page).to have_no_button(I18n.t('notifications.index.clear_all'))
    expect(page).to fit_the_phone_width
  end

  it 'clears the read notifications from the header on a desktop screen' do
    emulate_desktop_screen
    create(:notification, user: current_user, kind: 'log_reminder', data: { 'date' => '2026-11-11' },
                          read_at: Time.current)

    visit notifications_path
    click_on I18n.t('notifications.index.clear_all')

    expect(page).to have_text(I18n.t('notifications.index.empty.title'))
  end
end
