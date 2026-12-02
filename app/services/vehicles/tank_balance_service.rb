module Vehicles
  class TankBalanceService
    MOVES_LIMIT = 8
    EMPTY = { balance: 0, full: nil, status_key: :empty, last_fill: nil, moves: [], active: false, consumed: nil }.freeze

    def initialize(user:)
      @user = user
    end

    def call
      vehicle = @user.vehicle
      return EMPTY unless vehicle

      refuelings = vehicle.refuelings.chronological.to_a
      return EMPTY if refuelings.empty?

      anchor = vehicle.tank_anchor_date
      last_fill = refuelings.find(&:full_tank)
      full = last_fill&.total_amount
      debit_expenses = @user.expenses.tank_debits_since(anchor).chronological.to_a
      balance = compute_balance(refuelings, debit_expenses)

      {
        balance:    balance,
        full:       full,
        status_key: TankStatus.for(balance, full),
        last_fill:  last_fill,
        moves:      build_moves(refuelings, debit_expenses),
        active:     true,
        consumed:   consumed_since(last_fill, debit_expenses)
      }
    end

    private

    def consumed_since(last_fill, debit_expenses)
      return nil unless last_fill

      debits_since_fill = debit_expenses.select { |expense| expense.date >= last_fill.date }
      { amount: debits_since_fill.sum(&:amount), routes: debits_since_fill.size }
    end

    def compute_balance(refuelings, debit_expenses)
      credits = refuelings.sum(&:total_amount)
      debits = debit_expenses.sum(&:amount)
      credits - debits
    end

    def build_moves(refuelings, debit_expenses)
      credits = refuelings.map do |refueling|
        { kind: :credit, date: refueling.date, amount: refueling.total_amount,
          vendor: refueling.vendor, liters: refueling.liters, price_per_liter: refueling.price_per_liter,
          full_tank: refueling.full_tank, record: refueling }
      end
      debits = debit_expenses.map do |expense|
        { kind: :debit, date: expense.date, amount: -expense.amount, description: expense.description, record: expense }
      end

      (credits + debits).sort_by { |move| move[:date] }.reverse.first(MOVES_LIMIT)
    end
  end
end
