module Dashboard
  class MonthOverMonthChange
    def self.call(user:, year:, month:, ledger: nil, today: Date.current)
      new(user: user, year: year, month: month, ledger: ledger, today: today).call
    end

    def initialize(user:, year:, month:, ledger: nil, today: Date.current)
      @user = user
      @today = today
      @current_month = Date.new(year.to_i, month.to_i, 1)
      @previous_month = @current_month.prev_month
      @ledger = ledger || YearLedger.new(user: user, year: @current_month.year)
    end

    def call
      PercentChange.between(
        profit_between(@ledger, @current_month, current_last_day),
        profit_between(previous_ledger, @previous_month, previous_last_day)
      )
    end

    private

    def profit_between(ledger, first_day, last_day)
      (first_day..last_day).sum(0) { |date| ledger.earned_on(date) - ledger.spent_on(date) }
    end

    def in_progress?
      @today.beginning_of_month == @current_month
    end

    def current_last_day
      in_progress? ? @today : @current_month.end_of_month
    end

    def previous_last_day
      return @previous_month.end_of_month unless in_progress?

      [@previous_month + (@today.day - 1), @previous_month.end_of_month].min
    end

    def previous_ledger
      return @ledger if @previous_month.year == @current_month.year

      YearLedger.new(user: @user, year: @previous_month.year)
    end
  end
end
