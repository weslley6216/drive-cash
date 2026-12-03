class NotificationsEventJob < ApplicationJob
  queue_as :default
  limits_concurrency to: 1, key: ->(user_id) { user_id }

  def perform(user_id)
    user = User.find_by(id: user_id)
    return unless user

    created = Notifications::Sweeper.new(user: user, generators: Notifications::Registry::EVENT_GENERATORS).call
    return if Notifications::QuietHours.quiet?

    created.each { |notification| Notifications::PushDelivery.call(notification) }
  end
end
