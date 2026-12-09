module Goals
  class EditLock
    def self.call(goal)
      goal.locked_by?(DailyTotals.for_goals(user: goal.user, goals: [goal]).metric_for(goal))
    end
  end
end
