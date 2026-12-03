require 'rails_helper'

RSpec.describe 'Maintenances', type: :request do
  let(:current_user) { create(:user) }
  let(:vehicle) { create(:vehicle, user: current_user, odometer_km: 160_928) }

  before do
    vehicle
    login_as(current_user)
  end

  describe 'GET /maintenances/new' do
    it 'renders the modal form' do
      get new_maintenance_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include(I18n.t('maintenances.form.title_new'))
    end

    it 'offers every suggestion with its name, kind and interval' do
      get new_maintenance_path

      expect(response.body).to include('data-maintenance-suggestion-name-param="Troca de pneus"')
      expect(response.body).to include('data-maintenance-suggestion-kind-param="tires"')
      expect(response.body).to include('data-maintenance-suggestion-interval-param="50000"')
    end
  end

  describe 'POST /maintenances' do
    let(:valid_params) do
      { maintenance: { name: 'Troca de pneus', kind: 'tires', last_done_km: 158_310, interval_km: 50_000, estimated_cost: '1600.00' } }
    end

    it 'creates a maintenance and responds with modal clear and turbo_stream refresh' do
      post maintenances_path, params: valid_params, as: :turbo_stream

      expect(Maintenance.count).to eq(1)
      expect(response.media_type).to eq(Mime[:turbo_stream])
      expect(response.body).to include('action="update"').and include('action="refresh"')
    end

    it 'stores the free name and the kind' do
      post maintenances_path, params: valid_params, as: :turbo_stream

      maintenance = vehicle.maintenances.last
      expect([maintenance.name, maintenance.kind, maintenance.interval_km]).to eq(['Troca de pneus', 'tires', 50_000])
    end

    it 'rejects a name already used on the vehicle ignoring case and accents' do
      create(:maintenance, vehicle: vehicle, name: 'Troca de óleo')

      post maintenances_path, params: { maintenance: valid_params[:maintenance].merge(name: 'TROCA DE OLEO', kind: 'engine') }, as: :turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(I18n.t('activerecord.errors.models.maintenance.attributes.name_key.taken'))
      expect(vehicle.maintenances.count).to eq(1)
    end

    it 'rerenders form on invalid params' do
      post maintenances_path, params: { maintenance: { name: 'Troca de pneus', kind: 'tires', last_done_km: '' } }, as: :turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(I18n.t('maintenances.form.title_new'))
    end
  end

  describe 'GET /maintenances/:id/edit' do
    let(:maintenance) { create(:maintenance, vehicle: vehicle) }

    it 'renders the edit modal form' do
      get edit_maintenance_path(maintenance)

      expect(response).to have_http_status(:success)
      expect(response.body).to include(I18n.t('maintenances.form.title_edit'))
    end

    it 'shows the name without suggestions and offers removal' do
      get edit_maintenance_path(maintenance)

      expect(response.body).to include("value=\"#{maintenance.name}\"")
      expect(response.body).not_to include(I18n.t('maintenances.form.suggestions'))
      expect(response.body).to include(I18n.t('maintenances.form.remove'))
    end
  end

  describe 'PATCH /maintenances/:id' do
    let(:maintenance) { create(:maintenance, vehicle: vehicle, interval_km: 5_000) }

    it 'updates the interval and refreshes via turbo' do
      patch maintenance_path(maintenance), params: { maintenance: { interval_km: 8_000 } }, as: :turbo_stream

      expect(maintenance.reload.interval_km).to eq(8_000)
      expect(response.body).to include('action="refresh"')
    end

    it 'renames the maintenance and changes its kind' do
      patch maintenance_path(maintenance), params: { maintenance: { name: 'Óleo 5W30', kind: 'other' } }, as: :turbo_stream

      expect(maintenance.reload.slice(:name, :kind)).to eq('name' => 'Óleo 5W30', 'kind' => 'other')
    end

    it 'rerenders the form on invalid update' do
      patch maintenance_path(maintenance), params: { maintenance: { interval_km: '' } }, as: :turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(I18n.t('maintenances.form.title_edit'))
    end
  end

  describe 'DELETE /maintenances/:id' do
    let(:maintenance) { create(:maintenance, vehicle: vehicle) }

    before { maintenance }

    it 'destroys and redirects' do
      expect { delete maintenance_path(maintenance) }.to change(Maintenance, :count).by(-1)

      expect(response).to redirect_to(vehicle_path)
    end

    it 'destroys and responds with modal clear and turbo_stream refresh' do
      delete maintenance_path(maintenance), as: :turbo_stream

      expect(response.body).to include('action="update"').and include('action="refresh"')
    end

    it 'returns 404 for other user maintenance' do
      other = create(:vehicle)
      foreign = create(:maintenance, vehicle: other)

      delete maintenance_path(foreign)

      expect(response).to have_http_status(:not_found)
    end
  end
end
