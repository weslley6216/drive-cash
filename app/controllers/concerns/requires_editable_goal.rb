module RequiresEditableGoal
  extend ActiveSupport::Concern

  private

  def require_editable_goal
    return unless Goals::EditLock.call(@goal)

    flash[:alert] = t('goals.index.locked_not_editable')
    respond_with_modal_refresh(html_redirect: goals_path)
  end
end
