module Goals
  class AchievementsService
    STREAK_DAYS = 7
    RECENT_GOALS_LIMIT = 6
    RECENT_ANNUAL_GOALS_LIMIT = 2

    def initialize(user:, date: Date.current)
      @user = user
      @date = date
    end

    def call
      [annual_goal_badge, streak_badge, goal_completed_badge, best_day_badge].compact
    end

    private

    def streak_badge
      return nil unless streak?

      { type: :streak, days: STREAK_DAYS }
    end

    def streak?
      last_days = (0...STREAK_DAYS).map { |offset| @date - offset }
      earning_days = @user.earnings.where(date: last_days).distinct.pluck(:date)
      (last_days - earning_days).empty?
    end

    def annual_goal_badge
      goals = @user.goals.for_kind('annual')
        .where('period_start <= ? AND period_end >= ?', @date, @date.prev_year.beginning_of_year)
        .order(period_start: :desc)
        .limit(RECENT_ANNUAL_GOALS_LIMIT).to_a
      return nil if goals.empty?

      goal, metric = first_hit(goals)
      return nil unless goal

      { type: :annual_goal_completed, period_start: goal.period_start, percent: metric * 100 / goal.target_amount }
    end

    def goal_completed_badge
      goals = @user.goals.for_kind('monthly')
        .where('period_end < ?', @date)
        .order(period_end: :desc)
        .limit(RECENT_GOALS_LIMIT).to_a
      return nil if goals.empty?

      goal, metric = first_hit(goals)
      return nil unless goal

      { type: :goal_completed, period_start: goal.period_start, percent: metric * 100 / goal.target_amount }
    end

    def first_hit(goals)
      totals = DailyTotals.for_goals(user: @user, goals: goals)
      goals.each do |candidate|
        candidate_metric = totals.metric_for(candidate)
        return [candidate, candidate_metric] if candidate_metric >= candidate.target_amount
      end
      nil
    end

    def best_day_badge
      range = @date.beginning_of_month..@date.end_of_month
      best = @user.earnings.where(date: range).group(:date).sum(:amount).max_by { |_date, total| total }
      return nil unless best

      { type: :best_day, value: best.last, date: best.first }
    end
  end
end
