require 'rails_helper'

RSpec.describe Vehicles::OdometerReadingView, type: :component do
  let(:vehicle) { create(:vehicle, odometer_km: 160_928) }

  describe '#view_template' do
    context 'before any photo' do
      let(:html) { view_context.render(described_class.new(vehicle: vehicle)) }

      it 'wraps the body in the odometer_reading frame' do
        expect(html).to include('turbo-frame id="odometer_reading"')
      end

      it 'offers the panel photo above the km typed by hand' do
        expect(html.index(I18n.t('vehicle.odometer_reading.photo'))).to be < html.index(I18n.t('vehicle.odometer_reading.or_type'))
        expect(Capybara.string(html)).to have_css('label[for="odometer_photo_input"]', text: 'Ler pela foto do painel')
      end

      it 'prefills the field with the current km and shows it as the reading before' do
        expect(html).to include('value="160928"').and include('value="160.928"')
        expect(html).to include('Antes: 160.928 km')
      end

      it 'keeps the reading spinner hidden until a photo is chosen' do
        expect(Capybara.string(html)).to have_css('[data-odometer-photo-target="reading"].hidden', text: 'Lendo o odômetro…', visible: :all)
      end

      it 'submits the km to the vehicle with Confirmar km' do
        expect(html).to include('action="/vehicle"')
        expect(Capybara.string(html)).to have_button('Confirmar km')
      end
    end

    context 'when the photo was read' do
      let(:html) { view_context.render(described_class.new(vehicle: vehicle, attempted: true, reading_km: 161_482)) }

      it 'fills the field with the reading for the driver to check' do
        expect(html).to include('value="161482"').and include('value="161.482"')
        expect(html).to include('Lido da foto · confira')
        expect(html).to include('Antes: 160.928 km')
      end

      it 'wires the advance and the below-current cards to the current km' do
        expect(html).to include('data-odometer-preview-current-km-value="160928"')
        expect(html).to include('Atualiza o odômetro do veículo')
        expect(html).to include('Menor que o atual (160.928 km). Confirme só se for uma correção.')
      end

      it 'offers another photo instead of the first photo button' do
        expect(html).to include('Tentar outra foto')
        expect(html).not_to include(I18n.t('vehicle.odometer_reading.photo'))
      end
    end

    context 'when the photo could not be read' do
      let(:html) { view_context.render(described_class.new(vehicle: vehicle, attempted: true, reading_km: nil)) }

      it 'explains the failure with another photo and typing the km' do
        expect(html).to include('Não consegui ler o painel')
        expect(html).to include('Tire a foto com o painel aceso e o número inteiro aparecendo.')
        expect(html).to include('Tentar outra foto').and include('Digitar km')
        expect(html).to include('data-action="odometer-photo#focusField"')
      end

      it 'keeps the current km in the field without the read badge' do
        expect(html).to include('value="160928"')
        expect(html).not_to include(I18n.t('vehicle.odometer_reading.read_badge'))
      end
    end
  end
end
