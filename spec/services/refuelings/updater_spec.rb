require 'rails_helper'

RSpec.describe Refuelings::Updater do
  let(:user) { create(:user) }
  let(:vehicle) { create(:vehicle, user: user, odometer_km: 48_000, odometer_updated_at: Time.zone.local(2026, 6, 1)) }
  let(:refueling) { create(:refueling, vehicle: vehicle, odometer_km: 48_000, date: Date.new(2026, 6, 10)) }

  describe '.call' do
    it 'updates the refueling and returns success' do
      result = described_class.call(refueling: refueling, params: { total_amount: '200' })

      expect(result.success?).to be(true)
      expect(refueling.reload.total_amount).to eq(200)
    end

    it 'advances the vehicle odometer when the updated km is higher' do
      result = described_class.call(refueling: refueling, params: { odometer_km: '48500', date: Date.new(2026, 6, 22) })

      expect(vehicle.reload.odometer_km).to eq(48_500)
      expect(result.odometer_advanced).to be(true)
    end

    it 'flags the odometer as not advanced when the updated km is not higher' do
      result = described_class.call(refueling: refueling, params: { odometer_km: '47000', date: Date.new(2026, 6, 22) })

      expect(result.odometer_advanced).to be(false)
    end

    it 'returns failure and keeps the odometer when the update is invalid' do
      result = described_class.call(refueling: refueling, params: { total_amount: '0' })

      expect(result.success?).to be(false)
      expect(result.refueling.errors[:total_amount]).to be_present
      expect(vehicle.reload.odometer_km).to eq(48_000)
    end

    context 'with a linked fuel expense' do
      let(:expense) do
        create(:expense, user: user, category: 'fuel', amount: 180.50, date: Date.new(2026, 6, 10),
                         vendor: 'Posto Orense', description: 'Abastecimento')
      end
      let(:refueling) do
        create(:refueling, vehicle: vehicle, expense: expense, odometer_km: 48_000,
                           date: Date.new(2026, 6, 10), total_amount: 180.50, vendor: 'Posto Orense')
      end

      it 'carries the new amount, date and vendor to the expense' do
        described_class.call(refueling: refueling, params: { total_amount: '260', date: Date.new(2026, 6, 7), vendor: 'Posto Geladão' })

        expect(expense.reload).to have_attributes(amount: 260, date: Date.new(2026, 6, 7), vendor: 'Posto Geladão', description: 'Abastecimento')
      end

      it 'leaves the expense untouched when the update is invalid' do
        described_class.call(refueling: refueling, params: { total_amount: '0' })

        expect(expense.reload.amount).to eq(180.50)
      end

      it 'fails and rolls back the refueling change when the expense rejects the sync' do
        allow(expense).to receive(:update).and_return(false)
        allow(refueling).to receive(:expense).and_return(expense)

        result = described_class.call(refueling: refueling, params: { total_amount: '260' })

        expect(result.success?).to be(false)
        expect(refueling.reload.total_amount).to eq(180.50)
      end
    end
  end
end
