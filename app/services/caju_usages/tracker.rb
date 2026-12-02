module CajuUsages
  class Tracker
    Usage = Data.define(:used, :limit)

    def initialize(user, today: Date.current)
      @user = user
      @month = today.beginning_of_month
    end

    def usage
      Usage.new(used: used_messages, limit: CajuUsage::MONTHLY_LIMIT)
    end

    def exhausted?
      return false if @user.pro?

      used_messages >= CajuUsage::MONTHLY_LIMIT
    end

    def record!
      return if @user.pro?

      CajuUsage.insert({ user_id: @user.id, month: @month, messages_count: 0 }, unique_by: %i[user_id month])
      @user.caju_usages.where(month: @month).where(messages_count: ...CajuUsage::MONTHLY_LIMIT)
        .update_all(['messages_count = messages_count + 1, updated_at = ?', Time.current])
    end

    private

    def used_messages
      @user.caju_usages.find_by(month: @month)&.messages_count || 0
    end
  end
end
