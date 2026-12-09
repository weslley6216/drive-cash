require 'rails_helper'

RSpec.describe 'Vehicles::OdometerReadings::Events', type: :request do
  describe 'POST /vehicle/odometer_reading/events' do
    it 'logs the phone event of a photo reading' do
      login_as(create(:user))
      allow(Vehicles::OdometerReadingLog).to receive(:client)

      post vehicle_odometer_reading_events_path, params: { attempt: 'mabc12', stage: 'sent', detail: 'with_photo=true' }

      expect(response).to have_http_status(:no_content)
      expect(Vehicles::OdometerReadingLog).to have_received(:client)
        .with(attempt: 'mabc12', stage: 'sent', detail: 'with_photo=true')
    end

    it 'sends a visitor without a session to sign in' do
      post vehicle_odometer_reading_events_path, params: { attempt: 'mabc12', stage: 'sent', detail: '' }

      expect(response).to redirect_to(new_session_path)
    end
  end
end
