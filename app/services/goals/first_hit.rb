module Goals
  class FirstHit
    def initialize(goal:, totals:)
      @goal = goal
      @totals = totals
    end

    def day
      running = 0
      period.find { |candidate| @goal.reached_by?(running += @totals.metric_on(@goal, candidate)) }
    end

    private

    def period
      @goal.period_start..@goal.period_end
    end
  end
end
