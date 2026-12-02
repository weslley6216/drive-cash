require 'rails_helper'

RSpec.describe CajuUsage, type: :model do
  subject { build(:caju_usage) }

  it { is_expected.to belong_to(:user) }
  it { is_expected.to validate_presence_of(:month) }
  it { is_expected.to validate_uniqueness_of(:month).scoped_to(:user_id) }

  it do
    is_expected.to validate_numericality_of(:messages_count)
      .only_integer
      .is_greater_than_or_equal_to(0)
      .is_less_than_or_equal_to(described_class::MONTHLY_LIMIT)
  end

  it 'gives the free plan 10 Caju messages a month' do
    expect(described_class::MONTHLY_LIMIT).to eq(10)
  end
end
