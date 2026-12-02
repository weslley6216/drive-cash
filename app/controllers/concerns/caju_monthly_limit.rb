module CajuMonthlyLimit
  extend ActiveSupport::Concern

  private

  def caju_tracker
    @caju_tracker ||= CajuUsages::Tracker.new(current_user)
  end

  def caju_limit_reached?
    caju_tracker.exhausted?
  end

  def count_caju_message(result)
    caju_tracker.record! unless result[:failed]
  end

  def respond_with_caju_limit
    respond_to do |format|
      format.turbo_stream { render Chat::LimitReachedView.new }
    end
  end
end
