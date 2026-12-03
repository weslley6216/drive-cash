require 'rails_helper'

RSpec.describe PushSubscription, type: :model do
  subject { build(:push_subscription) }

  it { is_expected.to belong_to(:user) }
  it { is_expected.to validate_presence_of(:endpoint) }
  it { is_expected.to validate_presence_of(:p256dh) }
  it { is_expected.to validate_presence_of(:auth) }
  it { is_expected.to validate_uniqueness_of(:endpoint) }

  it 'is valid with the factory defaults' do
    expect(build(:push_subscription)).to be_valid
  end
end
