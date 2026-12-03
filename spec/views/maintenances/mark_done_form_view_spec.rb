require 'rails_helper'

RSpec.describe Maintenances::MarkDoneFormView, type: :component do
  describe '#view_template' do
    it 'renders title and subtitle from the maintenance' do
      vehicle = create(:vehicle, odometer_km: 160_928)
      maintenance = create(:maintenance, vehicle: vehicle, name: 'Troca de óleo', last_done_km: 155_600, interval_km: 5_000)
      request = Maintenances::MarkDoneRequest.new(maintenance: maintenance)

      html = view_context.render(described_class.new(request: request))

      expect(html).to include('Troca de óleo feita')
      expect(html).to include('155.600')
      expect(html).to include('5.000')
    end

    it 'prefills done_km with the odometer' do
      vehicle = create(:vehicle, odometer_km: 160_928)
      maintenance = create(:maintenance, vehicle: vehicle, name: 'Troca de óleo', last_done_km: 155_600)
      request = Maintenances::MarkDoneRequest.new(maintenance: maintenance)

      html = view_context.render(described_class.new(request: request))

      expect(html).to include('value="160928"')
    end

    it 'lists every other maintenance of the vehicle with none checked' do
      vehicle = create(:vehicle, odometer_km: 160_928)
      maintenance = create(:maintenance, vehicle: vehicle, name: 'Troca de óleo', last_done_km: 155_600)
      create(:maintenance, vehicle: vehicle, name: 'Filtro de ar', kind: 'filters', last_done_km: 150_800)
      create(:maintenance, vehicle: vehicle, name: 'Troca de pneus', kind: 'tires', last_done_km: 120_000)
      request = Maintenances::MarkDoneRequest.new(maintenance: maintenance)

      page = Capybara.string(view_context.render(described_class.new(request: request)))

      expect(page).to have_field('Filtro de ar', type: 'checkbox', checked: false)
      expect(page).to have_field('Troca de pneus', type: 'checkbox', checked: false)
      expect(page).to have_text(I18n.t('maintenances.mark_done.companions_hint'))
    end

    it 'omits the companions block when the vehicle has a single maintenance' do
      vehicle = create(:vehicle, odometer_km: 160_928)
      maintenance = create(:maintenance, vehicle: vehicle, name: 'Rodízio de pneus', kind: 'tires', last_done_km: 150_000)
      request = Maintenances::MarkDoneRequest.new(maintenance: maintenance)

      html = view_context.render(described_class.new(request: request))

      expect(html).not_to include(I18n.t('maintenances.mark_done.labels.companions'))
    end

    it 'renders the server error inline' do
      vehicle = create(:vehicle, odometer_km: 160_928)
      maintenance = create(:maintenance, vehicle: vehicle, name: 'Troca de óleo', last_done_km: 155_600)
      request = Maintenances::MarkDoneRequest.new(maintenance: maintenance, done_km: 154_900, companion_ids: [])
      request.valid?

      html = view_context.render(described_class.new(request: request))

      expect(html).to include(I18n.t('maintenances.mark_done.errors.below_last', km: '155.600'))
    end

    it 'exposes km rules to the Stimulus controller' do
      vehicle = create(:vehicle, odometer_km: 160_928)
      maintenance = create(:maintenance, vehicle: vehicle, name: 'Troca de óleo', last_done_km: 155_600)
      request = Maintenances::MarkDoneRequest.new(maintenance: maintenance)

      html = view_context.render(described_class.new(request: request))

      expect(html).to include('data-mark-done-km-odometer-value="160928"')
      expect(html).to include('data-mark-done-km-max-value="162928"')
      expect(html).to include('data-mark-done-km-last-km-value="155600"')
    end
  end
end
