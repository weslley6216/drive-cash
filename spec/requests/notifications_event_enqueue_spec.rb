require 'rails_helper'

RSpec.describe 'Notifications event sweep after a save', type: :request do
  let(:user) { create(:user) }

  before { login_as(user) }

  it 'enqueues the event sweep after a record is created' do
    expect {
      post records_path, params: { type: 'earning', record: { date: Date.current.to_s, amount: '245.00', platform: 'uber', trips_count: 7 } }
    }.to have_enqueued_job(NotificationsEventJob).with(user.id)
  end

  it 'does not enqueue the event sweep when the record is invalid' do
    expect {
      post records_path, params: { type: 'earning', record: { date: Date.current.to_s, amount: '', platform: 'uber' } }
    }.not_to have_enqueued_job(NotificationsEventJob)
  end

  it 'enqueues the event sweep after an earning is updated' do
    earning = create(:earning, user: user)

    expect {
      patch earning_path(earning), params: { record: { amount: '300.00' } }, as: :turbo_stream
    }.to have_enqueued_job(NotificationsEventJob).with(user.id)
  end

  it 'enqueues the event sweep after an expense is updated' do
    expense = create(:expense, user: user)

    expect {
      patch expense_path(expense), params: { record: { amount: '90.00' } }, as: :turbo_stream
    }.to have_enqueued_job(NotificationsEventJob).with(user.id)
  end

  it 'enqueues the event sweep after the vehicle odometer is updated' do
    create(:vehicle, user: user)

    expect {
      patch vehicle_path, params: { vehicle: { odometer_km: 49_000 } }, as: :turbo_stream
    }.to have_enqueued_job(NotificationsEventJob).with(user.id)
  end

  context 'with a vehicle' do
    let(:vehicle) { create(:vehicle, user: user) }

    it 'enqueues the event sweep after a refueling is created' do
      vehicle

      expect {
        post refuelings_path, params: { refueling: { date: Date.current.to_s, vendor: 'Posto Orense', liters: '32,5',
                                                     total_amount: '180,50', odometer_km: 48_230, full_tank: '1' } },
                              as:     :turbo_stream
      }.to have_enqueued_job(NotificationsEventJob).with(user.id)
    end

    it 'enqueues the event sweep after a maintenance is created' do
      vehicle

      expect {
        post maintenances_path, params: { maintenance: { name: 'Troca de pneus', kind: 'tires', last_done_km: 40_000,
                                                         interval_km: 50_000, estimated_cost: '1600.00' } },
                                as:     :turbo_stream
      }.to have_enqueued_job(NotificationsEventJob).with(user.id)
    end

    it 'enqueues the event sweep after a maintenance is marked done' do
      maintenance = create(:maintenance, vehicle: vehicle)

      expect {
        patch maintenance_mark_done_path(maintenance), params: { mark_done: { done_km: 48_230 } }, as: :turbo_stream
      }.to have_enqueued_job(NotificationsEventJob).with(user.id)
    end
  end

  it 'enqueues the event sweep after a goal is created' do
    expect {
      post goals_path, params: { goal: { kind: 'monthly', target_amount: '6000.00', metric: 'profit',
                                         period_start: Date.current.beginning_of_month.to_s,
                                         period_end: Date.current.end_of_month.to_s } }, as: :turbo_stream
    }.to have_enqueued_job(NotificationsEventJob).with(user.id)
  end

  it 'enqueues the event sweep after a record is confirmed in the chat' do
    parser = instance_double(Ai::ParserService, call: { type: :preview, action: 'create_expense',
                                                        summary: 'Despesa de R$ 45,00 em 22/04/2026',
                                                        params: { 'amount' => 45, 'category' => 'fuel', 'date' => '2026-04-22' } })
    allow(Ai::ParserService).to receive(:new).and_return(parser)
    post chat_message_path, params: { message: 'registra pra mim' }, as: :turbo_stream
    nonce = response.body[/name="confirm_nonce" value="([^"]+)"/, 1]

    expect {
      post chat_confirm_path, params: { record_action: 'create_expense', confirm_nonce: nonce,
                                        record: { amount: 45, category: 'fuel', date: '2026-04-22' } }, as: :turbo_stream
    }.to have_enqueued_job(NotificationsEventJob).with(user.id)
  end
end
