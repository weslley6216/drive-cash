require 'rails_helper'

RSpec.describe 'Maintenance form', type: :system, js: true do
  include ActionView::RecordIdentifier

  let(:current_user) { create(:user) }

  before do
    travel_to Time.zone.local(2026, 11, 29, 10, 0)
    @vehicle = create(:vehicle, user: current_user, brand: 'Honda', vehicle_model: 'Civic', year: 2018, odometer_km: 168_768)
    login_as(current_user)
  end

  it 'fills name, type and interval from a suggestion and saves a new tire change on a phone' do
    visit vehicle_path
    click_on I18n.t('vehicle.maintenances.add')

    expect(page).to have_css('h1', text: I18n.t('maintenances.form.title_new'))
    expect(page).to have_text('Honda Civic · 2018')
    expect(page).to have_text(I18n.t('maintenances.form.help.odometer', km: '168.768'))
    chips = all('label', text: /\A(Motor|Filtros|Pneus|Freios|Elétrica|Outros)\z/)
    expect(chips.size).to eq(6)
    expect(chips.map { |chip| box(chip)['top'] }.uniq.size).to eq(2)

    click_on 'Troca de pneus'

    expect(page).to have_field(I18n.t('maintenances.form.labels.name'), with: 'Troca de pneus')
    expect(page).to have_checked_field('Pneus', visible: :all)
    expect(page).to have_field(I18n.t('maintenances.form.labels.interval_km'), with: '50.000')
    expect(page).to have_text(I18n.t('maintenances.form.help.suggested'))
    expect(find(:button, 'Troca de pneus')['aria-pressed']).to eq('true')
    expect(find(:button, 'Troca de óleo')['aria-pressed']).to eq('false')
    expect(page).to fit_the_phone_width

    fill_in I18n.t('maintenances.form.labels.last_done_km'), with: '158310'
    click_on I18n.t('maintenances.form.buttons.save')

    expect(page).to have_css("##{dom_id(@vehicle.maintenances.last)}", text: 'Troca de pneus')
    maintenance = @vehicle.maintenances.last
    expect([maintenance.name, maintenance.kind, maintenance.interval_km, maintenance.last_done_km]).to eq(['Troca de pneus', 'tires', 50_000, 158_310])
  end

  it 'lets the user change the suggested values before saving' do
    visit vehicle_path
    click_on I18n.t('vehicle.maintenances.add')

    click_on 'Troca de óleo'
    fill_in I18n.t('maintenances.form.labels.name'), with: 'Óleo 5W30'
    choose 'Outros', allow_label_click: true
    fill_in I18n.t('maintenances.form.labels.interval_km'), with: '7000'
    fill_in I18n.t('maintenances.form.labels.last_done_km'), with: '165000'
    click_on I18n.t('maintenances.form.buttons.save')

    expect(page).to have_text('Óleo 5W30')
    maintenance = @vehicle.maintenances.last
    expect([maintenance.name, maintenance.kind, maintenance.interval_km]).to eq(['Óleo 5W30', 'other', 7_000])
  end

  it 'shows the duplicate name error inside the form' do
    create(:maintenance, vehicle: @vehicle, name: 'Troca de óleo', last_done_km: 165_000, interval_km: 5_000)
    visit vehicle_path
    click_on I18n.t('vehicle.maintenances.add')

    fill_in I18n.t('maintenances.form.labels.name'), with: 'troca de oleo'
    choose 'Motor', allow_label_click: true
    fill_in I18n.t('maintenances.form.labels.interval_km'), with: '5000'
    fill_in I18n.t('maintenances.form.labels.last_done_km'), with: '166000'
    click_on I18n.t('maintenances.form.buttons.save')

    form_panel = find_by_id('maintenance-form')
    expect(form_panel).to have_text(I18n.t('activerecord.errors.models.maintenance.attributes.name_key.taken'))
    expect(@vehicle.maintenances.count).to eq(1)
  end

  it 'opens the edit form without suggestions and with the mark-done hint on a phone' do
    oil = create(:maintenance, vehicle: @vehicle, name: 'Troca de óleo', last_done_km: 165_000, interval_km: 5_000)
    visit vehicle_path
    within("##{dom_id(oil)}") { click_on I18n.t('vehicle.maintenances.edit') }

    expect(page).to have_css('h1', text: I18n.t('maintenances.form.title_edit'))
    expect(page).to have_field(I18n.t('maintenances.form.labels.name'), with: 'Troca de óleo')
    expect(page).to have_checked_field('Motor', visible: :all)
    expect(page).to have_no_text(I18n.t('maintenances.form.suggestions'))
    expect(page).to have_text(I18n.t('maintenances.form.help.last_done_km'))
    expect(page).to have_button(I18n.t('maintenances.form.remove'))
    expect(page).to fit_the_phone_width
  end

  it 'renders the form as a 560px modal with six type chips in one row on a desktop screen' do
    emulate_desktop_screen
    visit vehicle_path
    click_on I18n.t('vehicle.maintenances.add')

    panel = find_by_id('maintenance-form')
    chips = all('label', text: /\A(Motor|Filtros|Pneus|Freios|Elétrica|Outros)\z/)

    expect(page).to have_css('h2', text: I18n.t('maintenances.form.title_new'))
    expect(box(panel)['width']).to be_within(1).of(560)
    expect(box(panel)['x']).to be_within(1).of((1280 - 560) / 2.0)
    expect(page).to have_text('Honda Civic · 2018 · odômetro 168.768 km')
    expect(chips.map { |chip| box(chip)['top'] }.uniq.size).to eq(1)
    expect(page).to have_button(I18n.t('maintenances.form.buttons.cancel'))
  end
end
