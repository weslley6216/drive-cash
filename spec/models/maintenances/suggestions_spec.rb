require 'rails_helper'

RSpec.describe Maintenances::Suggestions do
  describe '.all' do
    it 'lists the eight prototype suggestions in order with name, kind and interval' do
      rows = described_class.all.map { |suggestion| [suggestion.name, suggestion.kind, suggestion.interval_km] }

      expect(rows).to eq([
                           ['Troca de óleo', 'engine', 5_000],
                           ['Filtro de ar', 'filters', 10_000],
                           ['Filtro de óleo', 'filters', 10_000],
                           ['Rodízio de pneus', 'tires', 10_000],
                           ['Troca de pneus', 'tires', 50_000],
                           ['Pastilhas de freio', 'brakes', 30_000],
                           ['Velas', 'electrical', 40_000],
                           ['Correia dentada', 'engine', 60_000]
                         ])
    end

    it 'only uses kinds declared on the maintenance model' do
      expect(Maintenance::KINDS).to include(*described_class.all.map(&:kind))
    end
  end
end
