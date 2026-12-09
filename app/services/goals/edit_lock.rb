module Goals
  class EditLock
    def self.locked?(goal, current:)
      goal.ended? || current >= goal.target_amount
    end

    def self.call(goal)
      locked?(goal, current: DailyTotals.for_goals(user: goal.user, goals: [goal]).metric_for(goal))
    end
  end
end
