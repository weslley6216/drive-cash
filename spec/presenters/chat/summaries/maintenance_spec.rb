require 'rails_helper'

RSpec.describe Chat::Summaries::Maintenance do
  describe '#call' do
    it 'builds a maintenance summary with the name' do
      params = { 'name' => 'Troca de pneus', 'done_km' => 158_310 }

      result = described_class.new(params).call

      expect(result).to eq('Manutenção: Troca de pneus aos 158310 km')
    end

    it 'omits km part when done_km is absent' do
      params = { 'name' => 'Troca de pneus' }

      result = described_class.new(params).call

      expect(result).not_to include(' aos ')
    end
  end
end
