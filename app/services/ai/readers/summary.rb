module Ai
  module Readers
    class Summary
      def initialize(params, user:)
        @params = params
        @user = user
      end

      def call
        year = @params['year']&.to_i || Date.current.year
        month = @params['month']&.to_i.presence
        ledger = Dashboard::YearLedger.new(user: @user, year: year)
        stats = Dashboard::StatsService.new(year: year, month: month, user: @user, ledger: ledger).metrics

        {
          year:          year,
          month:         month,
          profit:        stats[:profit].to_f,
          earnings:      stats[:earnings].to_f,
          expenses:      stats[:expenses].to_f,
          profit_change: month && Dashboard::MonthOverMonthChange.call(user: @user, year: year, month: month, ledger: ledger),
          best_day:      month && Ai::Readers::BestDay.new(@params, user: @user).call
        }
      end
    end
  end
end
