require 'rails_helper'

RSpec.describe 'Notification preferences', type: :system, js: true do
  let(:user) { create(:user) }

  before do
    travel_to Time.zone.local(2026, 11, 11, 10, 0)
    login_as(user)
  end

  it 'turns a kind off from the Avisos screen on a phone' do
    visit edit_notification_preferences_path
    expect(page).to fit_the_phone_width

    toggle = find(:checkbox, 'Lembrete de registrar', visible: :all)
    toggle.find(:xpath, '..').click

    expect(page).to have_no_checked_field('Lembrete de registrar', visible: :all)
    expect(user.reload.notification_preferences).to eq('log_reminder' => false)
  end

  it 'dims a muted kind and leaves its toggle unchecked on a phone' do
    user.update!(notification_preferences: { 'log_reminder' => false })

    visit edit_notification_preferences_path

    title = find('p', text: I18n.t('notifications.preferences.kinds.log_reminder.title'))

    expect(title[:class]).to include('text-slate-500')
    expect(page).to have_css('.opacity-50', count: 1)
    expect(page).to have_no_checked_field(I18n.t('notifications.preferences.kinds.log_reminder.title'), visible: :all)
    expect(page).to fit_the_phone_width
  end

  it 'keeps the Avisos header still while the preferences scroll on a phone' do
    emulate_short_phone

    visit edit_notification_preferences_path

    expect(find('h1', text: I18n.t('notifications.preferences.title'))).to stay_pinned_while_the_content_scrolls
    expect(page).to fit_the_phone_width
  end

  it 'reaches the Avisos screen from Conta and goes back to it on a phone' do
    visit account_path

    click_on 'Avisos'

    expect(page).to have_current_path(edit_notification_preferences_path, ignore_query: true)
    expect(page).to have_text(I18n.t('notifications.preferences.mobile_subtitle'))

    click_on I18n.t('notifications.preferences.back')

    expect(page).to have_current_path(account_path)
  end

  it 'goes back to the notifications from the Avisos opened by the gear on a phone' do
    visit notifications_path
    click_on I18n.t('notifications.index.preferences')
    click_on I18n.t('notifications.preferences.back')

    expect(page).to have_current_path(notifications_path)
    expect(page).to fit_the_phone_width
  end

  it 'walks the chain back from the Avisos to the home on a phone' do
    visit root_path
    click_on I18n.t('notifications.index.title')
    click_on I18n.t('notifications.index.preferences')
    click_on I18n.t('notifications.preferences.back')

    expect(page).to have_current_path(notifications_path, ignore_query: true)

    click_on I18n.t('notifications.index.back')

    expect(page).to have_current_path(root_path)
  end

  it 'shows the breadcrumb on a desktop screen' do
    emulate_desktop_screen

    visit edit_notification_preferences_path

    expect(page).to have_text(I18n.t('notifications.preferences.breadcrumb.account'))
    expect(page).to have_text(I18n.t('notifications.preferences.breadcrumb.notifications'))
    expect(page).to have_text(I18n.t('notifications.preferences.desktop_subtitle'))
    expect(page).to have_no_link(I18n.t('notifications.preferences.back'))
  end
end
