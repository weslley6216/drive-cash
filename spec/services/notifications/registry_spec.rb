require 'rails_helper'

RSpec.describe Notifications::Registry do
  it 'lists every generator under the generators namespace' do
    expect(described_class::GENERATORS).to contain_exactly(
      Notifications::Generators::MaintenanceDue,
      Notifications::Generators::GoalReached,
      Notifications::Generators::GoalMissed,
      Notifications::Generators::TankLow,
      Notifications::Generators::WeeklySummary,
      Notifications::Generators::LogReminder
    )
  end

  it 'lists the generators that run when the user saves a record' do
    expect(described_class::EVENT_GENERATORS).to contain_exactly(
      Notifications::Generators::MaintenanceDue,
      Notifications::Generators::TankLow,
      Notifications::Generators::GoalReached
    )
  end

  it 'derives one kind per generator from its class name' do
    expect(described_class::KINDS).to contain_exactly(
      'maintenance_due', 'goal_reached', 'goal_missed', 'tank_low', 'weekly_summary', 'log_reminder'
    )
  end

  it 'resolves every registered kind to a presenter of the same name' do
    described_class::KINDS.each do |kind|
      expect { Notifications::Presenters.const_get(kind.camelize, false) }.not_to raise_error
    end
  end

  it 'orders kinds as the preferences screen shows them' do
    expect(described_class::KINDS).to eq(%w[maintenance_due tank_low goal_reached goal_missed weekly_summary log_reminder])
  end

  it 'derives the kind for a single generator' do
    expect(described_class.kind_for(Notifications::Generators::TankLow)).to eq('tank_low')
  end
end
