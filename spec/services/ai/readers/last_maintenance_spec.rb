require 'rails_helper'

RSpec.describe Ai::Readers::LastMaintenance do
  describe '#call' do
    it 'returns the maintenance with the given name ignoring case and accents' do
      user = create(:user)
      vehicle = create(:vehicle, user: user)
      maintenance = create(:maintenance, vehicle: vehicle, name: 'Troca de óleo', last_done_km: 50_000)
      create(:maintenance, vehicle: vehicle, name: 'Filtro de óleo', kind: 'filters', last_done_km: 40_000)

      result = described_class.new({ 'name' => 'TROCA DE OLEO' }, user: user).call

      expect(result).to eq(maintenance)
    end

    it 'returns last maintenance across items when name is absent' do
      user = create(:user)
      vehicle = create(:vehicle, user: user)
      create(:maintenance, vehicle: vehicle, name: 'Troca de óleo', last_done_km: 45_000)
      last = create(:maintenance, vehicle: vehicle, name: 'Filtro de óleo', kind: 'filters', last_done_km: 50_000)

      result = described_class.new({}, user: user).call

      expect(result).to eq(last)
    end

    it 'returns nil when user has no vehicle' do
      user = create(:user)

      result = described_class.new({ 'name' => 'Troca de óleo' }, user: user).call

      expect(result).to be_nil
    end
  end
end
