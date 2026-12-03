require 'rails_helper'

RSpec.describe Ai::Tools::UpdateMaintenance do
  describe '.declaration' do
    it 'asks for the maintenance name and an optional km' do
      parameters = described_class.declaration[:parameters]

      expect(parameters[:properties].keys).to eq(%i[name done_km])
      expect(parameters[:required]).to eq(['name'])
    end
  end
end
