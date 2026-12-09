require 'rails_helper'

RSpec.describe Vehicles::OdometerHeroComponent, type: :component do
  describe '#view_template' do
    it 'renders odometer formatted in pt-BR with unit' do
      html = view_context.render(described_class.new(current_km: 160_928, km_this_month: 1180, updated_days_ago: 3, stale: false))

      expect(html).to include('160.928')
      expect(html).to include(I18n.t('vehicle.odometer.unit'))
    end

    it 'renders the month delta with + prefix' do
      html = view_context.render(described_class.new(current_km: 160_928, km_this_month: 1180, updated_days_ago: 3, stale: false))

      expect(html).to include(I18n.t('vehicle.odometer.delta_month', value: '1.180'))
    end

    it 'shows a fresh pill without amber ring when the payload says the odometer is fresh' do
      html = view_context.render(described_class.new(current_km: 10, km_this_month: 0, updated_days_ago: 3, stale: false))

      expect(html).to include(I18n.t('vehicle.odometer.fresh', count: 3))
      expect(html).not_to include('ring-amber-400/60')
    end

    it 'shows a pulsing stale nudge with amber ring when the payload says the odometer is stale' do
      html = view_context.render(described_class.new(current_km: 10, km_this_month: 0, updated_days_ago: 10, stale: true))

      expect(html).to include(I18n.t('vehicle.odometer.stale', count: 10))
      expect(html).to include('animate-ping')
      expect(html).to include('ring-amber-400/60')
    end

    it 'names a never-updated odometer as unknown' do
      html = view_context.render(described_class.new(current_km: 10, km_this_month: 0, updated_days_ago: nil, stale: true))

      expect(html).to include(I18n.t('vehicle.odometer.stale_unknown'))
      expect(html).to include('ring-amber-400/60')
    end

    it 'says the odometer was updated today when confirmed on the same day' do
      html = view_context.render(described_class.new(current_km: 10, km_this_month: 0, updated_days_ago: 0, stale: false))

      expect(html).to include('Atualizado hoje')
    end

    it 'keeps the photo reading caption without the coming soon tag' do
      html = view_context.render(described_class.new(current_km: 10, km_this_month: 0, updated_days_ago: 3, stale: false))

      expect(html).to include(I18n.t('vehicle.odometer.photo_hint'))
      expect(html).not_to include('em breve')
    end

    it 'renders the camera update button on mobile' do
      html = view_context.render(described_class.new(current_km: 10, km_this_month: 0, updated_days_ago: 3, stale: false))

      expect(html).to include(I18n.t('vehicle.odometer.update'))
    end

    it 'renders desktop sizing without the inline button' do
      html = view_context.render(described_class.new(current_km: 10, km_this_month: 0, updated_days_ago: 3, stale: false, variant: :desktop))

      expect(html).to include('lg:text-5xl')
      expect(html).not_to include(I18n.t('vehicle.odometer.update'))
    end

    it 'adds the daily pace to the month delta on the desktop card' do
      html = view_context.render(described_class.new(current_km: 10, km_this_month: 1180, updated_days_ago: 3, stale: false, variant: :desktop))

      expect(html).to include(I18n.t('vehicle.odometer.delta_month_desktop', value: '1.180', daily: 39))
    end

    it 'keeps the plain month delta on mobile' do
      html = view_context.render(described_class.new(current_km: 10, km_this_month: 1180, updated_days_ago: 3, stale: false))

      expect(html).not_to include('km/dia')
    end
  end
end
