module Chat
  class LimitReachedView < ApplicationView
    include Chat::BubbleMixin

    def view_template
      raw turbo_stream.append('chat_messages') { limit_bubble }
    end

    private

    def limit_bubble
      div(class: 'flex items-start gap-2') do
        sparkles_icon
        div(class: 'bg-white border border-slate-200 px-4 py-2.5 rounded-2xl rounded-tl-sm max-w-[80%] text-sm text-slate-700 shadow-sm leading-relaxed') do
          p { t('chat.limit.reached', limit: CajuUsage::MONTHLY_LIMIT) }
          a(
            href:  helpers.plan_path,
            data:  { turbo_frame: '_top' },
            class: 'inline-flex items-center min-h-11 mt-2 px-4 bg-slate-50 border border-slate-200 text-slate-600 text-xs font-medium rounded-full hover:bg-white hover:border-violet-300 hover:text-violet-600 transition-all shadow-sm active:scale-95 cursor-pointer'
          ) { t('chat.limit.cta') }
        end
      end
    end
  end
end
