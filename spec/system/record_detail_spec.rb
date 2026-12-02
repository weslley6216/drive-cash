require 'rails_helper'

RSpec.describe 'Record detail', type: :system, js: true do
  let(:current_user) { create(:user) }

  before do
    travel_to Time.zone.local(2026, 7, 2, 10, 0)
    login_as(current_user)
  end

  it 'opens the history expense as a bottom sheet with the receipt fields on a phone' do
    create(:expense, user: current_user, category: 'maintenance', amount: 1240, date: Date.new(2026, 7, 1),
                     vendor: 'Tenda Atacado', description: 'Pneus', installment_series_id: SecureRandom.uuid,
                     installment_number: 2, installment_count: 3, created_at: Time.zone.local(2026, 7, 1, 12, 54))
    visit history_path

    find("a[aria-label='#{I18n.t('history.index.open.expense')}']", match: :first).click

    sheet = find('turbo-frame#modal [data-controller="modal"] > div')
    expect(page).to have_text('Quarta-feira, 1 jul 2026')
    expect(page).to have_text('2 de 3')
    expect(page).to have_text('Registrado em 1 jul 2026 às 12:54')
    expect(page).to have_no_text('Ver parcelas')
    expect((box(sheet)['y'] + box(sheet)['height']).round).to eq(844)
    expect(page).to fit_the_phone_width
  end

  it 'edits the history expense from the receipt with the record form on a phone' do
    create(:expense, user: current_user, category: 'maintenance', amount: 80, date: Date.new(2026, 7, 1))
    visit history_path
    find("a[aria-label='#{I18n.t('history.index.open.expense')}']", match: :first).click

    click_on I18n.t('records.show_view.edit')

    expect(page).to have_css('p', text: I18n.t('records.edit_view.title'))
    expect(page).to fit_the_phone_width
  end

  it 'deletes the history expense from the receipt after confirming on a phone' do
    create(:expense, user: current_user, category: 'maintenance', amount: 80, date: Date.new(2026, 7, 1))
    visit history_path
    find("a[aria-label='#{I18n.t('history.index.open.expense')}']", match: :first).click

    click_on I18n.t('records.show_view.delete')
    within('[data-confirm-action-target="overlay"]') { click_on I18n.t('records.edit_view.delete_confirm') }

    expect(page).to have_text(I18n.t('dashboard.expenses_detail_view.empty'))
    expect(current_user.expenses.count).to eq(0)
  end

  it 'opens the linked refueling form from the history fuel expense on a phone' do
    vehicle = create(:vehicle, user: current_user)
    expense = create(:expense, user: current_user, category: 'fuel', amount: 260, date: Date.new(2026, 7, 1))
    create(:refueling, vehicle: vehicle, expense: expense, total_amount: 260, odometer_km: 160_928, date: Date.new(2026, 7, 1))
    visit history_path
    find("a[aria-label='#{I18n.t('history.index.open.expense')}']", match: :first).click

    expect(page).to have_text(I18n.t('records.show_view.refueling'))
    expect(page).to have_text('160.928 km')

    click_on I18n.t('records.show_view.edit')

    expect(page).to have_css('h2', text: I18n.t('refuelings.form.title_edit'))
    expect(page).to fit_the_phone_width
  end

  it 'opens the month earning from the home drill-down and comes back to it on a phone' do
    create(:earning, user: current_user, date: Date.new(2026, 7, 1), amount: 175, platform: 'uber', notes: 'Turno da tarde')
    visit root_path
    find('#stats_grid a', text: /\A#{I18n.t('dashboard.index_view.stats.earnings.title')}/i).click
    find('turbo-frame#modal a', text: 'Julho').click

    find("turbo-frame#modal a[href^='/earnings/']").click

    expect(page).to have_text('Turno da tarde')
    expect(page).to have_text(I18n.t('records.show_view.status.received').upcase)
    expect(page).to fit_the_phone_width

    find("a[aria-label='#{I18n.t('records.show_view.back')}']").click

    expect(page).to have_css('h2', text: I18n.t('dashboard.earnings_detail_view.title_month'))
  end

  it 'opens a refueling and a route debit from the tank moves on a phone' do
    vehicle = create(:vehicle, user: current_user, odometer_km: 160_928)
    create(:refueling, vehicle: vehicle, vendor: 'Posto Orense', odometer_km: 160_928, liters: 44.1, total_amount: 260, date: Date.new(2026, 6, 7))
    create(:expense, user: current_user, category: 'fuel', amount: 45, date: Date.new(2026, 6, 9), description: 'Rota Shopee')
    visit refuelings_path

    find('a', text: I18n.t('vehicle.moves.full_tank'), match: :first).click

    expect(page).to have_text(I18n.t('records.show_view.refueling'))
    expect(page).to have_text('160.928 km')
    expect(page).to fit_the_phone_width

    page.driver.browser.mouse.click(x: 5, y: 5)
    find('a', text: 'Rota Shopee', match: :first).click

    expect(page).to have_text(I18n.t('records.show_view.status.paid').upcase)
    expect(page).to have_text('Rota Shopee')
    expect(page).to have_no_text('Km do odômetro')
  end

  it 'opens the refueling from the vehicle tank preview on a phone' do
    vehicle = create(:vehicle, user: current_user, odometer_km: 160_928)
    create(:refueling, vehicle: vehicle, vendor: 'Posto Orense', odometer_km: 160_928, date: Date.new(2026, 6, 7))
    visit vehicle_path

    find('a', text: I18n.t('vehicle.moves.full_tank'), match: :first).click

    expect(page).to have_text('160.928 km')
    expect(page).to fit_the_phone_width
  end

  it 'opens the refueling from the vehicle tank preview on a desktop screen' do
    emulate_desktop_screen
    vehicle = create(:vehicle, user: current_user, odometer_km: 160_928)
    create(:refueling, vehicle: vehicle, vendor: 'Posto Orense', odometer_km: 160_928, date: Date.new(2026, 6, 7))
    visit vehicle_path

    find('a', text: I18n.t('vehicle.moves.full_tank'), match: :first).click

    card = box(find('turbo-frame#modal [data-controller="modal"] > div'))
    expect(page).to have_text('160.928 km')
    expect(card['width'].round).to eq(440)
  end

  it 'opens the tank table row as the receipt modal on a desktop screen' do
    emulate_desktop_screen
    vehicle = create(:vehicle, user: current_user, odometer_km: 160_928)
    create(:refueling, vehicle: vehicle, vendor: 'Posto Orense', odometer_km: 160_928, date: Date.new(2026, 6, 7))
    visit refuelings_path

    find('a', text: 'Posto Orense', match: :first).click

    card = box(find('turbo-frame#modal [data-controller="modal"] > div'))
    expect(page).to have_css('h2', text: I18n.t('records.show_view.title'))
    expect(card['width'].round).to eq(440)
  end

  it 'opens the history table row as the centered receipt modal on a desktop screen' do
    emulate_desktop_screen
    create(:expense, user: current_user, category: 'maintenance', amount: 80, date: Date.new(2026, 7, 1), vendor: 'Tenda Atacado')
    visit history_path

    cell = box(find('td', text: 'Tenda Atacado'))
    page.driver.browser.mouse.click(x: cell['x'] + (cell['width'] / 2), y: cell['y'] + (cell['height'] / 2))

    card = box(find('turbo-frame#modal [data-controller="modal"] > div'))
    expect(page).to have_css('h2', text: I18n.t('records.show_view.title'))
    expect(card['width'].round).to eq(440)
    expect(card['x'] + (card['width'] / 2)).to be_within(1).of(640)
  end
end
