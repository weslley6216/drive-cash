module Notifications
  class PushInviteComponent < ApplicationComponent
    def render? = Notifications::Vapid.configured?

    def view_template
      div(class: 'hidden rounded-2xl bg-blue-50 border border-blue-200 p-4 mb-4 lg:mb-6',
          data:  { controller:                        'push-invite push-subscription',
                   push_subscription_vapid_key_value: Notifications::Vapid.keys[:public_key],
                   push_subscription_url_value:       helpers.push_subscription_path }) do
        p(class: 'text-base font-bold text-slate-900') { t('notifications.push.invite.title') }
        p(class: 'text-xs text-slate-600 mt-1 leading-relaxed') { t('notifications.push.invite.subtitle') }
        div(class: 'grid grid-cols-2 gap-2 mt-3') do
          button(class: 'bg-blue-600 text-white rounded-xl py-3 text-sm font-semibold',
                 data:  { action: 'click->push-subscription#enable click->push-invite#dismiss' }) { t('notifications.push.invite.enable') }
          button(class: 'bg-white border border-slate-200 text-slate-700 rounded-xl py-3 text-sm font-semibold',
                 data:  { action: 'click->push-invite#dismiss' }) { t('notifications.push.invite.later') }
        end
      end
    end
  end
end
