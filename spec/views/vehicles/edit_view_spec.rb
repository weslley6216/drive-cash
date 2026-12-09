require 'rails_helper'

RSpec.describe Vehicles::EditView, type: :component do
  let(:vehicle) { create(:vehicle, odometer_km: 160_928) }
  let(:html) { view_context.render(described_class.new(vehicle: vehicle)) }

  describe '#view_template' do
    it 'titles the modal Atualizar km inside the modal frame' do
      expect(html).to include('turbo-frame id="modal"')
      expect(Capybara.string(html)).to have_css('h2', text: 'Atualizar km')
      expect(html).to include('turbo-frame id="odometer_reading"')
    end

    it 'opens the rear camera from a file input kept out of every form' do
      page = Capybara.string(html)
      input = page.find('#odometer_photo_input', visible: :all)

      expect(input[:type]).to eq('file')
      expect(input[:accept]).to eq('image/*')
      expect(input[:capture]).to eq('environment')
      expect(input['data-action']).to eq('change->odometer-photo#read')
      expect(page).to have_no_css('form #odometer_photo_input', visible: :all)
    end

    it 'posts the photo as a plain text field to the odometer reading frame' do
      form = Capybara.string(html).find("form[action='/vehicle/odometer_reading']", visible: :all)

      expect(form['data-turbo-frame']).to eq('odometer_reading')
      expect(form[:enctype]).to be_nil
      expect(form).to have_css('input[type="hidden"][name="photo"][data-odometer-photo-target="photo"]', visible: :all)
    end
  end
end
