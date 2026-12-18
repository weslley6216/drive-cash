module Goals
  class ProgressService
    MIN_DAYS_FOR_PROJECTION = 3

    def initialize(user:, date: Date.current, daily_totals: nil)
      @user = user
      @date = date
      @daily_totals = daily_totals
    end

    def call
      {
        weekly:       progress_for('weekly'),
        monthly:      monthly,
        annual:       progress_for('annual'),
        achievements: AchievementsService.new(user: @user, date: @date).call
      }
    end

    def monthly
      progress_for('monthly')
    end

    def past_goals(kind, limit: 12)
      goals = @user.goals.for_kind(kind).where('period_end < ?', @date)
        .order(period_end: :desc).limit(limit).to_a
      return [] if goals.empty?

      totals = DailyTotals.for_goals(user: @user, goals: goals)

      goals.map { |goal| base_progress(goal, totals) }
    end

    private

    def progress_for(kind)
      goal = @user.goals.for_kind(kind).active_at(@date).first
      return nil unless goal

      totals = totals_for(goal.period_start..goal.period_end)
      base = base_progress(goal, totals)
      goal.kind_weekly? ? base.merge(days: days_breakdown(goal, totals)) : base.merge(projection_for(goal, base[:current]))
    end

    def base_progress(goal, totals)
      target = goal.target_amount
      current = totals.metric_for(goal)
      hit_on = FirstHit.new(goal: goal, totals: totals).day
      reached = goal.reached_by?(current)

      {
        goal:    goal,
        current: current,
        target:  target,
        percent: target.zero? ? 0 : (current / target * 100),
        reached: reached,
        hit_on:  hit_on,
        slipped: hit_on.present? && !reached,
        locked:  goal.locked_by?(hit_on)
      }
    end

    def projection_for(goal, current)
      total_days = (goal.period_end - goal.period_start).to_i + 1
      days_elapsed = [(@date - goal.period_start).to_i + 1, 1].max
      days_remaining = [(goal.period_end - @date).to_i + 1, 0].max
      target = goal.target_amount
      reached = goal.reached_by?(current)

      {
        projection:        projection_value(current, total_days, days_elapsed, reached),
        on_track:          reached || (current * (total_days.to_f / days_elapsed) >= target),
        ended:             goal.ended?,
        tracking:          !reached && days_elapsed < MIN_DAYS_FOR_PROJECTION,
        surplus:           reached ? current - target : 0,
        daily_pace:        days_elapsed.zero? ? 0 : current / days_elapsed,
        remaining_per_day: remaining_per_day(target, current, days_remaining, reached),
        days_remaining:    days_remaining
      }
    end

    def projection_value(current, total_days, days_elapsed, reached)
      return current if reached
      return nil if days_elapsed < MIN_DAYS_FOR_PROJECTION

      current * (total_days.to_f / days_elapsed)
    end

    def remaining_per_day(target, current, days_remaining, reached)
      return 0 if reached || days_remaining.zero?

      [(target - current) / days_remaining, 0].max
    end

    def days_breakdown(goal, totals)
      range = goal.period_start..goal.period_end

      range.map do |day|
        { date: day, today: day == @date, done: day < @date, value: totals.metric_on(goal, day) }
      end
    end

    def totals_for(range)
      return @daily_totals if @daily_totals&.covers?(range)

      DailyTotals.for(user: @user, range: range)
    end
  end
end
