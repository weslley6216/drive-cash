require 'rails_helper'

RSpec.describe CajuUsages::Tracker do
  let(:user) { create(:user) }
  let(:tracker) { described_class.new(user, today: Date.new(2026, 11, 18)) }

  describe '#usage' do
    it 'starts the month with no messages used out of the free limit' do
      expect(tracker.usage).to eq(described_class::Usage.new(used: 0, limit: CajuUsage::MONTHLY_LIMIT))
    end

    it 'reads only the messages of the current month' do
      create(:caju_usage, user: user, month: Date.new(2026, 10, 1), messages_count: 10)
      create(:caju_usage, user: user, month: Date.new(2026, 11, 1), messages_count: 4)

      expect(tracker.usage.used).to eq(4)
    end

    it 'ignores the messages of another user' do
      create(:caju_usage, month: Date.new(2026, 11, 1), messages_count: 6)

      expect(tracker.usage.used).to eq(0)
    end
  end

  describe '#exhausted?' do
    it 'blocks a free user who used the whole limit this month' do
      create(:caju_usage, user: user, month: Date.new(2026, 11, 1), messages_count: 10)

      expect(tracker).to be_exhausted
    end

    it 'lets a free user with messages left keep chatting' do
      create(:caju_usage, user: user, month: Date.new(2026, 11, 1), messages_count: 9)

      expect(tracker).not_to be_exhausted
    end

    it 'frees the limit again when a new month starts' do
      create(:caju_usage, user: user, month: Date.new(2026, 11, 1), messages_count: 10)

      expect(described_class.new(user, today: Date.new(2026, 12, 1))).not_to be_exhausted
    end

    it 'never blocks a PRO user' do
      pro_user = create(:user, :pro)
      create(:caju_usage, user: pro_user, month: Date.new(2026, 11, 1), messages_count: 10)

      expect(described_class.new(pro_user, today: Date.new(2026, 11, 18))).not_to be_exhausted
    end
  end

  describe '#record!' do
    it 'opens the month with the first message' do
      tracker.record!

      expect(user.caju_usages.find_by(month: Date.new(2026, 11, 1)).messages_count).to eq(1)
    end

    it 'adds one message to the month already open' do
      create(:caju_usage, user: user, month: Date.new(2026, 11, 1), messages_count: 3)

      tracker.record!

      expect(tracker.usage.used).to eq(4)
    end

    it 'never counts past the monthly limit' do
      create(:caju_usage, user: user, month: Date.new(2026, 11, 1), messages_count: 10)

      tracker.record!

      expect(tracker.usage.used).to eq(10)
    end

    it 'does not count the messages of a PRO user' do
      pro_user = create(:user, :pro)

      described_class.new(pro_user, today: Date.new(2026, 11, 18)).record!

      expect(pro_user.caju_usages).to be_empty
    end
  end
end
