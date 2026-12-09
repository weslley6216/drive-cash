require 'rails_helper'

RSpec.describe 'Vehicle odometer photo', type: :system, js: true do
  let(:current_user) { create(:user) }
  let(:vehicle) { create(:vehicle, user: current_user, odometer_km: 160_928, odometer_updated_at: 3.days.ago) }

  before do
    travel_to Time.zone.local(2026, 12, 8, 10, 0)
    vehicle
    login_as(current_user)
  end

  it 'reads the km from a panel photo, shows the reading to check and saves it on a phone' do
    gate = Queue.new
    allow(Llm::Client).to receive(:read_image) do
      gate.pop(timeout: 5)
      { 'odometer_km' => 161_482 }
    end
    visit vehicle_path

    click_on I18n.t('vehicle.odometer.update')

    expect(page).to have_css('h2', text: 'Atualizar km')
    expect(page).to have_no_text('Confirme só se for uma correção.')

    attach_file 'Ler pela foto do painel', Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true

    expect(page).to have_text('Lendo o odômetro…')
    expect(page).to have_button('Confirmar km', disabled: true)
    expect(page).to have_no_css('#loading-overlay')

    gate << :read

    expect(page).to have_text('Lido da foto · confira')
    expect(page).to have_field(with: '161.482')
    expect(page).to have_text('Antes: 160.928 km')
    expect(page).to have_text('160.928 → 161.482 km · +554 km')
    expect(page).to have_css('label', text: 'Tentar outra foto')
    expect(box(find('[data-odometer-preview-target="advance"]'))['top'] - box(find('p', text: 'Antes: 160.928 km'))['bottom']).to be >= 16
    expect(box(find('label', text: 'Tentar outra foto'))['top'] - box(find('[data-odometer-preview-target="advance"]'))['bottom']).to be >= 16
    expect(page).to fit_the_phone_width

    click_on 'Confirmar km'

    expect(page).to have_no_css('h2', text: 'Atualizar km')
    expect(page).to have_text('161.482')
    expect(page).to have_text('Atualizado hoje')
  end

  it 'reports each step of the photo reading from the phone to the server log' do
    stages = []
    allow(Llm::Client).to receive(:read_image).and_return({ 'odometer_km' => 161_482 })
    allow(Vehicles::OdometerReadingLog).to receive(:client) { |stage:, **| stages << stage }
    visit vehicle_path
    click_on I18n.t('vehicle.odometer.update')

    attach_file 'Ler pela foto do painel', Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true

    expect(page).to have_text('Lido da foto · confira')
    wait_until { stages.include?('rendered') }
    expect(stages).to include('picked', 'resized', 'sent', 'response', 'submit_end', 'rendered')
  end

  it 'warns without blocking when the photo reads less than the current km on a phone' do
    allow(Llm::Client).to receive(:read_image).and_return({ 'odometer_km' => 106_928 })
    visit vehicle_path
    click_on I18n.t('vehicle.odometer.update')

    attach_file 'Ler pela foto do painel', Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true

    expect(page).to have_text('Menor que o atual (160.928 km). Confirme só se for uma correção.')
    expect(page).to have_no_text('Atualiza o odômetro do veículo')
    expect(page).to fit_the_phone_width

    click_on 'Confirmar km'

    expect(page).to have_no_css('h2', text: 'Atualizar km')
    expect(page).to have_text('106.928')
  end

  it 'offers another photo or typing the km when the panel is unreadable on a phone' do
    allow(Llm::Client).to receive(:read_image).and_return({ 'odometer_km' => nil })
    visit vehicle_path
    click_on I18n.t('vehicle.odometer.update')

    attach_file 'Ler pela foto do painel', Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true

    expect(page).to have_text('Não consegui ler o painel')
    expect(page).to have_text('Tire a foto com o painel aceso e o número inteiro aparecendo.')
    expect(box(find('label', text: 'Tentar outra foto'))['height']).to be >= 44
    expect(box(find_button('Digitar km'))['height']).to be >= 44
    expect(page).to fit_the_phone_width

    click_on 'Digitar km'

    expect(page.evaluate_script('document.activeElement.dataset.odometerPhotoTarget')).to eq('field')
  end

  it 'stops waiting and offers another photo or typing when the reading gets no answer on a phone' do
    gate = Queue.new
    allow(Llm::Client).to receive(:read_image) do
      gate.pop(timeout: 5)
      { 'odometer_km' => 161_482 }
    end
    visit vehicle_path
    click_on I18n.t('vehicle.odometer.update')
    page.execute_script("document.querySelector('[data-controller=\"odometer-photo\"]').dataset.odometerPhotoTimeoutValue = '500'")

    attach_file 'Ler pela foto do painel', Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true

    expect(page).to have_text('Não consegui ler o painel')
    expect(page).to have_no_text('Lendo o odômetro…')
    expect(page).to have_css('label', text: 'Tentar outra foto')
    expect(page).to fit_the_phone_width

    gate << :read
  end

  it 'answers unreadable without asking the model when the browser cannot decode the photo on a phone' do
    allow(Llm::Client).to receive(:read_image)
    visit vehicle_path
    click_on I18n.t('vehicle.odometer.update')

    attach_file 'Ler pela foto do painel', Rails.root.join('spec/fixtures/files/undecodable.jpg'), make_visible: true

    expect(page).to have_text('Não consegui ler o painel')
    expect(Llm::Client).not_to have_received(:read_image)
  end

  it 'stamps today when the driver confirms the same km on a phone' do
    visit vehicle_path
    click_on I18n.t('vehicle.odometer.update')

    click_on 'Confirmar km'

    expect(page).to have_no_css('h2', text: 'Atualizar km')
    expect(page).to have_text('Atualizado hoje')
  end

  it 'opens the photo reading from the topbar Atualizar km on a desktop screen' do
    allow(Llm::Client).to receive(:read_image).and_return({ 'odometer_km' => 161_482 })
    emulate_desktop_screen
    visit vehicle_path

    within('header', text: I18n.t('vehicle.title')) { click_on I18n.t('vehicle.odometer.update') }
    attach_file 'Ler pela foto do painel', Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true

    expect(page).to have_text('Lido da foto · confira')
    expect(page).to have_text('160.928 → 161.482 km · +554 km')

    click_on 'Confirmar km'

    expect(page).to have_text('Atualizado hoje')
  end
end
