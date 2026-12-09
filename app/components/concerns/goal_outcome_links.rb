module GoalOutcomeLinks
  def goal_outcome_return_path(goal)
    helpers.goal_outcome_path(goal, goal.period_start, return_to: helpers.request.fullpath)
  end

  def outcome_card(progress, classes, &)
    return div(class: classes, &) unless progress[:reached]

    link_to(goal_outcome_return_path(progress[:goal]), class: "block #{classes} hover:bg-slate-50", &)
  end
end
