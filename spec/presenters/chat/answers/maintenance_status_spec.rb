require 'rails_helper'

RSpec.describe Chat::Answers::MaintenanceStatus do
  describe '#call' do
    it 'returns no_data when data is nil' do
      result = described_class.new(nil).call

      expect(result).to eq(I18n.t('chat.answer.no_data'))
    end

    it 'returns all ok when no maintenances are urgent' do
      data = { maintenances: [] }

      result = described_class.new(data).call

      expect(result).to include('em dia')
    end

    it 'lists urgent maintenances with their name and status' do
      status = double(status_key: :overdue, maintenance: double(name: 'Troca de óleo'))
      data = { maintenances: [status] }

      result = described_class.new(data).call

      expect(result).to include('Troca de óleo')
      expect(result).to include(I18n.t('vehicle.maintenances.status.overdue'))
    end
  end
end
