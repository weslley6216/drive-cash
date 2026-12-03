require 'rails_helper'

RSpec.describe Chat::MaintenanceUpdater do
  describe '#persist' do
    it 'updates last_done_km when the name matches ignoring case and accents' do
      user = create(:user)
      vehicle = create(:vehicle, user: user, odometer_km: 50_000)
      create(:maintenance, vehicle: vehicle, name: 'Troca de óleo', last_done_km: 45_000)

      result = described_class.new.persist({ 'name' => 'troca de oleo', 'done_km' => 50_000 }, user: user)

      expect(result.success?).to be true
      expect(result.record.last_done_km).to eq(50_000)
    end

    it 'uses current odometer when done_km is absent' do
      user = create(:user)
      vehicle = create(:vehicle, user: user, odometer_km: 55_000)
      create(:maintenance, vehicle: vehicle, name: 'Troca de óleo', last_done_km: 45_000)

      result = described_class.new.persist({ 'name' => 'Troca de óleo' }, user: user)

      expect(result.record.last_done_km).to eq(55_000)
    end

    it 'returns failure when user has no vehicle' do
      user = create(:user)

      result = described_class.new.persist({ 'name' => 'Troca de óleo' }, user: user)

      expect(result.success?).to be false
    end

    it 'lists the registered items when the name does not match' do
      user = create(:user)
      vehicle = create(:vehicle, user: user)
      create(:maintenance, vehicle: vehicle, name: 'Troca de óleo')
      create(:maintenance, vehicle: vehicle, name: 'Filtro de ar', kind: 'filters')

      result = described_class.new.persist({ 'name' => 'Bateria' }, user: user)

      expect(result.success?).to be false
      expect(result.errors).to eq([I18n.t('chat.errors.maintenance_not_found', items: 'Filtro de ar, Troca de óleo')])
    end

    it 'tells the user to register a maintenance when the vehicle has none' do
      user = create(:user)
      create(:vehicle, user: user)

      result = described_class.new.persist({ 'name' => 'Troca de óleo' }, user: user)

      expect(result.errors).to eq([I18n.t('chat.errors.no_maintenances')])
    end

    it 'returns failure when update violates validation' do
      user = create(:user)
      vehicle = create(:vehicle, user: user, odometer_km: 50_000)
      create(:maintenance, vehicle: vehicle, name: 'Troca de óleo', last_done_km: 45_000)

      result = described_class.new.persist({ 'name' => 'Troca de óleo', 'done_km' => 40_000 }, user: user)

      expect(result.success?).to be false
      expect(result.errors).to be_present
    end

    it 'rejects done_km below the last recorded km' do
      user = create(:user)
      vehicle = create(:vehicle, user: user, odometer_km: 50_000)
      create(:maintenance, vehicle: vehicle, name: 'Troca de óleo', last_done_km: 45_000)

      result = described_class.new.persist({ 'name' => 'Troca de óleo', 'done_km' => 40_000 }, user: user)

      expect(result.errors).to eq([I18n.t('maintenances.mark_done.errors.below_last', km: '45.000')])
    end

    it 'syncs the odometer when done_km is ahead' do
      user = create(:user)
      vehicle = create(:vehicle, user: user, odometer_km: 50_000)
      create(:maintenance, vehicle: vehicle, name: 'Troca de óleo', last_done_km: 45_000)

      described_class.new.persist({ 'name' => 'Troca de óleo', 'done_km' => 51_000 }, user: user)

      expect(vehicle.reload.odometer_km).to eq(51_000)
    end

    it 'does not touch companions' do
      user = create(:user)
      vehicle = create(:vehicle, user: user, odometer_km: 50_000)
      create(:maintenance, vehicle: vehicle, name: 'Troca de óleo', last_done_km: 45_000)
      oil_filter = create(:maintenance, vehicle: vehicle, name: 'Filtro de óleo', kind: 'filters', last_done_km: 44_000)

      described_class.new.persist({ 'name' => 'Troca de óleo', 'done_km' => 50_000 }, user: user)

      expect(oil_filter.reload.last_done_km).to eq(44_000)
    end
  end
end
