module Goals
  class EditLock
    def self.call(goal)
      totals = DailyTotals.for_goals(user: goal.user, goals: [goal])
      goal.locked_by?(FirstHit.new(goal: goal, totals: totals).day)
    end
  end
end
