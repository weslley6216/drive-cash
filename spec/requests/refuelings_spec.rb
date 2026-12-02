require 'rails_helper'

RSpec.describe 'Refuelings', type: :request do
  let(:current_user) { create(:user) }
  let(:vehicle) { create(:vehicle, user: current_user) }

  before do
    vehicle
    login_as(current_user)
  end

  describe 'GET /refuelings' do
    it 'renders the tank moves page with credits and debits' do
      create(:refueling, vehicle: vehicle, vendor: 'Posto Orense', full_tank: true,
                         date: Date.new(2026, 6, 1), total_amount: 260)
      create(:expense, user: current_user, category: 'fuel', amount: 45,
                       date: Date.new(2026, 6, 5), description: 'Rota IFood')

      get refuelings_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include(I18n.t('vehicle.moves.page_title'))
      expect(response.body).to include('Posto Orense')
      expect(response.body).to include('Rota IFood')
    end

    it 'renders the empty state with the refuel call to action' do
      get refuelings_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include(I18n.t('vehicle.moves.empty.title'))
      expect(response.body).to include(I18n.t('vehicle.moves.empty.description'))
      expect(response.body).to include(%(href="#{new_refueling_path}"))
      expect(response.body).to include('data-turbo-frame="modal"')
    end

    it 'groups the moves under the tank that opened them' do
      create(:refueling, vehicle: vehicle, full_tank: true, date: Date.new(2026, 5, 19), total_amount: 254)
      create(:refueling, vehicle: vehicle, full_tank: true, date: Date.new(2026, 5, 28), total_amount: 250)

      get refuelings_path

      expect(response.body).to include(I18n.t('vehicle.moves.cycle.title', date: '28 mai'))
      expect(response.body).to include(I18n.t('vehicle.moves.cycle.title', date: '19 mai'))
      expect(response.body).to include('id="tank_cycle_2026-05-28"')
    end

    it 'redirects to vehicle page when user has no vehicle' do
      other = create(:user)
      login_as(other)

      get refuelings_path

      expect(response).to redirect_to(vehicle_path)
    end
  end

  describe 'GET /refuelings/new' do
    it 'renders the modal form' do
      get new_refueling_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include(I18n.t('refuelings.form.title_new'))
    end

    it 'prefills vendor and odometer from the active tank' do
      vehicle.update!(odometer_km: 160_928)
      create(:refueling, vehicle: vehicle, full_tank: true, vendor: 'Posto Orense', date: Date.current - 1)

      get new_refueling_path

      expect(response.body).to include('value="Posto Orense"')
      expect(response.body).to include('value="160928"')
    end

    it 'shows a liters placeholder on the liters field and a money placeholder on the total field' do
      get new_refueling_path

      page = Nokogiri::HTML(response.body)
      expect(page.at_css('input[name="refueling[liters]"]').previous_element['placeholder']).to eq('0,00 L')
      expect(page.at_css('input[name="refueling[total_amount]"]').previous_element['placeholder']).to eq('R$ 0,00')
    end

    it 'shows vendor chips for the recent vendors used on this vehicle' do
      create(:refueling, vehicle: vehicle, vendor: 'Geladão', date: Date.current)

      get new_refueling_path

      expect(response.body).to include('data-vendor-chips-vendor-param="Geladão"')
    end

    it 'does not show vendor chips when the vehicle has no refuelings yet' do
      get new_refueling_path

      expect(response.body).not_to include('data-vendor-chips-vendor-param')
    end
  end

  describe 'POST /refuelings' do
    let(:valid_params) do
      { refueling: { date: Date.current.to_s, vendor: 'Posto Orense',
                     liters: '32,5', total_amount: '180,50', odometer_km: 48_230,
                     full_tank: '1' } }
    end

    it 'creates a refueling and responds with modal clear and turbo_stream refresh' do
      post refuelings_path, params: valid_params, as: :turbo_stream

      expect(Refueling.count).to eq(1)
      expect(response.body).to include('action="update"').and include('action="refresh"')
    end

    it 'rerenders form on invalid params' do
      post refuelings_path, params: { refueling: { liters: '' } }, as: :turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'redirects html to /vehicle' do
      post refuelings_path, params: valid_params

      expect(response).to redirect_to(vehicle_path)
    end

    it 'advances vehicle odometer when create includes a higher km' do
      vehicle.update!(odometer_km: 48_000, odometer_updated_at: Time.zone.local(2026, 6, 1))

      post refuelings_path, params: valid_params, as: :turbo_stream

      expect(vehicle.reload.odometer_km).to eq(48_230)
    end

    it 'flashes the odometer-synced notice when the reading advances the odometer' do
      vehicle.update!(odometer_km: 48_000, odometer_updated_at: Time.zone.local(2026, 6, 1))

      post refuelings_path, params: valid_params

      expect(flash[:notice]).to eq(I18n.t('refuelings.flash.odometer_synced', km: '48.230'))
    end

    it 'flashes the generic notice when the reading does not advance the odometer' do
      vehicle.update!(odometer_km: 50_000, odometer_updated_at: Time.zone.local(2026, 6, 1))

      post refuelings_path, params: valid_params

      expect(flash[:notice]).to eq(I18n.t('refuelings.flash.created'))
    end

    it 'does not recede vehicle odometer when create has a lower km' do
      vehicle.update!(odometer_km: 50_000, odometer_updated_at: Time.zone.local(2026, 6, 1))

      post refuelings_path, params: valid_params, as: :turbo_stream

      expect(vehicle.reload.odometer_km).to eq(50_000)
    end
  end

  describe 'GET /refuelings/:id' do
    it 'renders the refueling receipt with the odometer and the edit form link' do
      refueling = create(:refueling, vehicle: vehicle, vendor: 'Posto Orense', odometer_km: 160_928, liters: 44.1,
                                     total_amount: 260, full_tank: false)

      get refueling_path(refueling)

      expect(response).to have_http_status(:success)
      expect(response.body).to include(I18n.t('records.show_view.refueling'))
      expect(response.body).to include('Posto Orense')
      expect(response.body).to include('160.928 km')
      expect(response.body).to include('44,1 L')
      expect(response.body).to include(I18n.t('records.show_view.tank.partial'))
      expect(response.body).to include(%(href="#{edit_refueling_path(refueling)}"))
    end

    it 'returns 404 for other user refueling' do
      foreign = create(:refueling, vehicle: create(:vehicle))

      get refueling_path(foreign)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'GET /refuelings/:id/edit' do
    let(:refueling) { create(:refueling, vehicle: vehicle) }

    it 'renders the edit modal form' do
      get edit_refueling_path(refueling)

      expect(response).to have_http_status(:success)
      expect(response.body).to include(I18n.t('refuelings.form.title_edit'))
    end
  end

  describe 'PATCH /refuelings/:id' do
    let(:refueling) { create(:refueling, vehicle: vehicle) }

    it 'updates and refreshes' do
      patch refueling_path(refueling), params: { refueling: { liters: '30,0' } }, as: :turbo_stream

      expect(refueling.reload.liters).to eq(30.0)
    end

    it 'rerenders form on invalid update' do
      patch refueling_path(refueling), params: { refueling: { total_amount: '' } }, as: :turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'advances vehicle odometer when update raises the km' do
      vehicle.update!(odometer_km: 50_000, odometer_updated_at: Time.zone.local(2026, 6, 1))
      refueling.update_column(:odometer_km, 49_000)

      patch refueling_path(refueling), params: { refueling: { odometer_km: 51_000 } }, as: :turbo_stream

      expect(vehicle.reload.odometer_km).to eq(51_000)
    end
  end

  describe 'DELETE /refuelings/:id' do
    let(:refueling) { create(:refueling, vehicle: vehicle) }

    before { refueling }

    it 'destroys and redirects' do
      expect { delete refueling_path(refueling) }.to change(Refueling, :count).by(-1)

      expect(response).to redirect_to(vehicle_path)
    end

    it 'deletes the linked fuel expense together with the refueling' do
      expense = create(:expense, user: current_user, category: 'fuel')
      linked = create(:refueling, vehicle: vehicle, expense: expense)

      expect { delete refueling_path(linked), as: :turbo_stream }.to change(Expense, :count).by(-1)
    end

    it 'closes the receipt and refreshes the page behind it' do
      delete refueling_path(refueling), as: :turbo_stream

      expect(response.body).to include('action="update"').and include('action="refresh"')
    end

    it 'returns 404 for other user refueling' do
      other = create(:vehicle)
      foreign = create(:refueling, vehicle: other)

      delete refueling_path(foreign)

      expect(response).to have_http_status(:not_found)
    end
  end
end
