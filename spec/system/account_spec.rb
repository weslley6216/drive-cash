require 'rails_helper'

RSpec.describe 'Account', type: :system, js: true do
  let(:current_user) { create(:user) }

  before { login_as(current_user) }

  it 'keeps the account header still at the prototype 20px gutter while the groups scroll on a phone' do
    emulate_short_phone

    visit account_path

    title = find('h1', text: I18n.t('account.show_view.heading'))

    expect(box(title)['x'].round).to eq(20)
    expect(title).to stay_pinned_while_the_content_scrolls
    expect(page).to fit_the_phone_width
  end

  it 'lists the account groups and keeps sign-out behind a confirmation on a phone' do
    create(:vehicle, user: current_user, vehicle_model: 'Onix', year: 2021, odometer_km: 48_412)

    visit account_path

    expect(page).to have_text(I18n.t('account.items.personal_data.label'))
    expect(page).to have_text(I18n.t('account.items.notification_preferences.label'))
    expect(page).to have_text(I18n.t('account.items.vehicle.label'))
    expect(page).to have_text(I18n.t('account.items.help.label'))

    click_button I18n.t('account.show_view.sign_out_button')

    expect(page).to have_css('[data-confirm-action-target="overlay"]', text: I18n.t('account.show_view.logout_modal.headline'))
    expect(page).to have_current_path(account_path)
    expect(page).to fit_the_phone_width
  end

  it 'tags the plan row with the neutral plan badge on a phone' do
    visit account_path

    plan_row = find(:link, href: plan_path, text: I18n.t('account.items.plan.label'))
    badge = plan_row.find('span', text: /#{I18n.t('plans.names.free')}/i)

    expect(badge.evaluate_script('getComputedStyle(this).color')).to eq('rgb(71, 85, 105)')
    expect(page).to fit_the_phone_width
  end

  it 'heads the desktop screen with the shared topbar ending in the bell without actions' do
    create(:notification, user: current_user)
    emulate_desktop_screen

    visit account_path

    topbar = find('header', text: I18n.t('account.show_view.heading'))

    expect(topbar).to have_text(I18n.t('account.show_view.desktop_subtitle'))
    expect(topbar.find(:link, 'Notificações, 1 não lida')).to have_css('span.bg-red-500', text: '1')
    expect(topbar).to have_no_css('span.w-px')
  end
end
