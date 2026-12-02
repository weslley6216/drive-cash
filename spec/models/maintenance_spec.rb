require 'rails_helper'

RSpec.describe Maintenance, type: :model do
  describe '#progress' do
    it 'computes percentage of interval consumed since last done' do
      vehicle = create(:vehicle, odometer_km: 160_928)
      maintenance = build(:maintenance, vehicle: vehicle, last_done_km: 158_318, interval_km: 5_000)

      expect(maintenance.progress).to be_within(0.01).of(52.2)
    end
  end

  describe '#target and #km_until' do
    it 'returns remaining km to the target' do
      vehicle = create(:vehicle, odometer_km: 160_928)
      maintenance = build(:maintenance, vehicle: vehicle, last_done_km: 158_318, interval_km: 5_000)

      expect(maintenance.target).to eq(163_318)
      expect(maintenance.km_until).to eq(2_390)
    end

    it 'returns negative when overdue' do
      vehicle = create(:vehicle, odometer_km: 160_928)
      maintenance = build(:maintenance, vehicle: vehicle, last_done_km: 150_000, interval_km: 5_000)

      expect(maintenance.km_until).to eq(-5_928)
    end
  end

  describe 'kinds' do
    it 'defines the six prototype kinds' do
      expect(described_class.kinds.keys).to eq(%w[engine filters tires brakes electrical other])
    end
  end

  describe '.name_key_for' do
    it 'drops case, accents and extra spaces' do
      expect(described_class.name_key_for('  Troca  de ÓLEO ')).to eq('troca de oleo')
    end
  end

  describe '.named' do
    it 'finds the maintenance by name ignoring case and accents' do
      vehicle = create(:vehicle)
      oil_change = create(:maintenance, vehicle: vehicle, name: 'Troca de óleo')
      create(:maintenance, vehicle: vehicle, name: 'Filtro de óleo')

      expect(vehicle.maintenances.named('TROCA DE OLEO')).to eq([oil_change])
    end
  end

  describe '#companions' do
    it 'lists the other maintenances of the vehicle ordered by name' do
      vehicle = create(:vehicle)
      oil_change = create(:maintenance, vehicle: vehicle, name: 'Troca de óleo')
      tires = create(:maintenance, vehicle: vehicle, name: 'Troca de pneus', kind: 'tires')
      air_filter = create(:maintenance, vehicle: vehicle, name: 'Filtro de ar', kind: 'filters')
      create(:maintenance, name: 'Velas', kind: 'electrical')

      expect(oil_change.companions).to eq([air_filter, tires])
    end
  end

  describe 'validations' do
    it 'is invalid when last_done_km is beyond odometer plus the allowed margin' do
      vehicle = create(:vehicle, odometer_km: 160_000)
      maintenance = build(:maintenance, vehicle: vehicle, last_done_km: 162_001)

      expect(maintenance).not_to be_valid
      expect(maintenance.errors[:last_done_km]).to be_present
    end

    it 'accepts last_done_km exactly at the margin' do
      vehicle = create(:vehicle, odometer_km: 160_000)
      maintenance = build(:maintenance, vehicle: vehicle, last_done_km: 162_000)

      expect(maintenance).to be_valid
    end

    it 'requires last_done_km and interval_km' do
      maintenance = described_class.new

      expect(maintenance).not_to be_valid
      expect(maintenance.errors.attribute_names).to include(:last_done_km, :interval_km)
    end

    it 'allows estimated_cost to be blank' do
      maintenance = build(:maintenance, estimated_cost: nil)

      expect(maintenance).to be_valid
    end

    it 'rejects negative estimated_cost' do
      maintenance = build(:maintenance, estimated_cost: -1)

      maintenance.valid?

      expect(maintenance.errors[:estimated_cost]).to be_present
    end

    it 'requires name and kind' do
      maintenance = described_class.new

      expect(maintenance).not_to be_valid
      expect(maintenance.errors.attribute_names).to include(:name, :kind)
    end

    it 'rejects a kind outside the list' do
      maintenance = build(:maintenance, kind: 'gearbox')

      expect(maintenance).not_to be_valid
      expect(maintenance.errors[:kind]).to be_present
    end

    it 'rejects a name longer than the limit' do
      maintenance = build(:maintenance, name: 'a' * (described_class::MAX_NAME_LENGTH + 1))

      expect(maintenance).not_to be_valid
      expect(maintenance.errors[:name]).to be_present
    end

    it 'squishes the name and derives the name key before validation' do
      maintenance = build(:maintenance, name: '  Troca  de ÓLEO ')

      maintenance.valid?

      expect(maintenance.name).to eq('Troca de ÓLEO')
      expect(maintenance.name_key).to eq('troca de oleo')
    end

    it 'rejects the same name on the vehicle ignoring case and accents' do
      vehicle = create(:vehicle)
      create(:maintenance, vehicle: vehicle, name: 'Troca de óleo')
      duplicate = build(:maintenance, vehicle: vehicle, name: 'TROCA DE OLEO')

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:name_key]).to include(I18n.t('activerecord.errors.models.maintenance.attributes.name_key.taken'))
    end

    it 'allows the same name on different vehicles' do
      create(:maintenance, vehicle: create(:vehicle), name: 'Troca de óleo')
      other = build(:maintenance, vehicle: create(:vehicle), name: 'Troca de óleo')

      expect(other).to be_valid
    end
  end
end
