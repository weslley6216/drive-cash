require 'rails_helper'

RSpec.describe 'Vehicles::OdometerReadings', type: :request do
  let(:current_user) { create(:user) }
  let(:photo) { "data:image/jpeg;base64,#{Base64.strict_encode64('jpeg-bytes')}" }

  before { login_as(current_user) }

  describe 'POST /vehicle/odometer_reading' do
    context 'with a vehicle' do
      before { create(:vehicle, user: current_user, odometer_km: 160_928) }

      it 'answers the frame with the km read from the photo' do
        allow(Vehicles::OdometerReader).to receive(:call).with(photo: photo).and_return(161_482)

        post vehicle_odometer_reading_path, params: { photo: photo }

        expect(response).to have_http_status(:success)
        expect(response.body).to include('turbo-frame id="odometer_reading"')
        expect(response.body).to include('value="161482"').and include(I18n.t('vehicle.odometer_reading.read_badge'))
      end

      it 'answers the frame with the unreadable panel when nothing was read' do
        allow(Vehicles::OdometerReader).to receive(:call).and_return(nil)

        post vehicle_odometer_reading_path, params: { photo: photo }

        expect(response).to have_http_status(:success)
        expect(response.body).to include(I18n.t('vehicle.odometer_reading.unreadable_title'))
      end

      it 'answers the frame with the unreadable panel when the browser could not shrink the photo' do
        post vehicle_odometer_reading_path, params: { photo: '' }

        expect(response).to have_http_status(:success)
        expect(response.body).to include(I18n.t('vehicle.odometer_reading.unreadable_title'))
      end

      it 'keeps the photo out of the request log' do
        filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)

        expect(filter.filter('photo' => photo)).to eq('photo' => '[FILTERED]')
      end
    end

    context 'without a vehicle' do
      it 'sends the driver to register the vehicle' do
        post vehicle_odometer_reading_path, params: { photo: photo }

        expect(response).to redirect_to(vehicle_path)
      end
    end
  end
end
