module Notifications
  class PushDeviceCardComponent < ApplicationComponent
    def render? = Notifications::Vapid.configured?

    def view_template
      section(class: 'bg-white rounded-xl shadow-sm border border-slate-100',
              data:  { controller: 'push-subscription', push_subscription_vapid_key_value: Notifications::Vapid.keys[:public_key],
                       push_subscription_url_value: helpers.push_subscription_path }) do
        div(class: 'flex items-start gap-3 px-4 py-3.5') do
          render IconTileComponent.new(icon: PhlexIcons::Lucide::Smartphone, palette_key: :info)
          content
          div(class: 'pt-1.5') { toggle }
        end
      end
    end

    private

    def content
      div(class: 'flex-1 min-w-0') do
        p(class: 'text-sm font-semibold text-slate-800') { t('notifications.push.card.title') }
        p(class: 'text-xs text-slate-500 mt-0.5 leading-snug') { t('notifications.push.card.description') }
        hint(:blocked)
        hint(:unsupported)
        hint(:iosInstall, key: 'ios_install')
      end
    end

    def hint(target, key: target.to_s)
      p(class: 'text-xs text-slate-500 mt-1 leading-snug hidden', data: { push_subscription_target: target }) do
        t("notifications.push.card.states.#{key}")
      end
    end

    def toggle
      render ToggleSwitchComponent.new(checked: false, aria_label: t('notifications.push.card.title'),
                                       data: { push_subscription_target: 'toggle', action: 'change->push-subscription#toggle' })
    end
  end
end
