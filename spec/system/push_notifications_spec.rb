require 'rails_helper'

RSpec.describe 'Push notifications', type: :system, js: true do
  let(:user) { create(:user) }

  before do
    travel_to Time.zone.local(2026, 12, 3, 10, 0)
    login_as(user)
  end

  it 'turns push on for this phone from the top of Avisos' do
    install_fake_push

    visit edit_notification_preferences_path
    card = find('section', text: I18n.t('notifications.push.card.title'))
    card.find(:checkbox, I18n.t('notifications.push.card.title'), visible: :all).find(:xpath, '..').click

    expect(card).to have_checked_field(I18n.t('notifications.push.card.title'), visible: :all)
    expect(user.push_subscriptions.sole.endpoint).to eq('https://push.example/fake-device')
    expect(box(card)['bottom']).to be < box(find('p', text: I18n.t('notifications.preferences.kinds.maintenance_due.title')))['top']
    expect(page).to fit_the_phone_width
  end

  it 'turns push off for this phone' do
    install_fake_push(permission: 'granted')
    visit edit_notification_preferences_path
    toggle = find(:checkbox, I18n.t('notifications.push.card.title'), visible: :all)
    toggle.find(:xpath, '..').click
    expect(page).to have_checked_field(I18n.t('notifications.push.card.title'), visible: :all)

    toggle.find(:xpath, '..').click

    expect(page).to have_no_checked_field(I18n.t('notifications.push.card.title'), visible: :all)
    expect(user.push_subscriptions).to be_empty
  end

  it 'shows the blocked state with the toggle disabled' do
    install_fake_push(permission: 'denied')

    visit edit_notification_preferences_path

    expect(page).to have_text(I18n.t('notifications.push.card.states.blocked'))
    expect(page).to have_field(I18n.t('notifications.push.card.title'), disabled: true, visible: :all)
    expect(page).to fit_the_phone_width
  end

  it 'shows the iPhone install hint outside the Home Screen' do
    install_fake_push(ios_browser: true)

    visit edit_notification_preferences_path

    expect(page).to have_text(I18n.t('notifications.push.card.states.ios_install'))
    expect(page).to have_field(I18n.t('notifications.push.card.title'), disabled: true, visible: :all)
    expect(page).to fit_the_phone_width
  end

  it 'shows the card above the list on a desktop screen' do
    emulate_desktop_screen
    install_fake_push

    visit edit_notification_preferences_path

    expect(page).to have_css('section', text: I18n.t('notifications.push.card.title'))
    expect(page).to have_text(I18n.t('notifications.push.card.description'))
  end

  context 'with a record saved' do
    before { create(:earning, user: user, date: Date.current, amount: 245) }

    it 'asks the system permission only after Ativar and subscribes the phone' do
      install_fake_push

      visit root_path
      expect(page).to have_text(I18n.t('notifications.push.invite.title'))
      expect(page.evaluate_script('window.__permissionRequests')).to eq(0)
      click_on I18n.t('notifications.push.invite.enable')

      expect(page).to have_no_text(I18n.t('notifications.push.invite.title'))
      expect(page.evaluate_script('window.__permissionRequests')).to eq(1)
      expect(user.push_subscriptions.count).to eq(1)
      expect(page).to fit_the_phone_width
    end

    it 'dismisses the invite for good on this device' do
      install_fake_push

      visit root_path
      click_on I18n.t('notifications.push.invite.later')
      visit root_path

      expect(page).to have_no_text(I18n.t('notifications.push.invite.title'))
      expect(page.evaluate_script('window.__permissionRequests')).to eq(0)
    end

    it 'keeps the invite away when the device already decided the permission' do
      install_fake_push(permission: 'denied')

      visit root_path

      expect(page).to have_no_text(I18n.t('notifications.push.invite.title'))
    end

    it 'shows the invite on a desktop screen' do
      emulate_desktop_screen
      install_fake_push

      visit root_path

      expect(page).to have_text(I18n.t('notifications.push.invite.title'))
      expect(page).to have_button(I18n.t('notifications.push.invite.enable'))
    end
  end
end
