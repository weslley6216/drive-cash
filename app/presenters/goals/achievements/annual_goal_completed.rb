module Goals
  module Achievements
    class AnnualGoalCompleted < Base
      private

      def interpolations
        { period: @raw[:period_start].year, percent: format_percentage(@raw[:percent]) }
      end
    end
  end
end
