module Chat
  class IndexView < ApplicationView
    include Formatting
    include Chat::BubbleMixin

    SCREEN = 'flex-1 flex flex-col min-h-0 px-5 safe-top pb-4 sm:p-6 lg:max-w-2xl lg:mx-auto lg:w-full'.freeze
    CHIPS = %i[monthly_profit fuel_spending best_day].freeze

    def initialize(messages: [])
      @messages = messages
    end

    def view_template
      render LayoutComponent.new(title: "DriveCash — #{t('chat.index.header')}") do
        div(
          class: SCREEN,
          data:  {
            controller:                     'chat speech',
            action:                         'keydown.esc@window->speech#cancel keydown.enter@window->speech#sendWithEnter',
            speech_transcription_url_value: chat_transcription_path,
            speech_max_seconds_value:       Ai::Transcriber::MAX_RECORDING_SECONDS
          }
        ) do
          header_section
          messages_section
          input_section
          ui_templates
          render Chat::VoicePanelComponent.new
        end

        turbo_frame_tag 'modal'
      end
    end

    private

    def header_section
      div(class: 'flex items-center justify-between pt-2 sm:pt-0 mb-4 flex-shrink-0') do
        div(class: 'flex items-center gap-2.5') do
          link_to(root_path, class: 'text-slate-400 hover:text-slate-600 transition-colors p-1 -ml-1') do
            render PhlexIcons::Lucide::ArrowLeft.new(class: 'w-5 h-5')
          end
          header_avatar

          div do
            h1(class: 'text-sm font-bold text-slate-800 leading-tight') { t('chat.index.header') }
            p(class: 'text-[11px] text-emerald-600 font-medium flex items-center gap-1') do
              span(class: 'w-1.5 h-1.5 rounded-full bg-emerald-500')
              plain t('chat.index.subtitle')
            end
          end
        end

        link_to(
          chat_clear_path,
          data:  { turbo_method: :delete },
          class: 'text-xs text-slate-400 hover:text-red-500 transition-colors'
        ) { t('chat.index.clear') }
      end
    end

    def header_avatar
      div(class: 'w-8 h-8 rounded-full bg-violet-100 flex items-center justify-center flex-shrink-0') do
        render PhlexIcons::Lucide::Sparkles.new(class: 'w-[17px] h-[17px] text-violet-600')
      end
    end

    def messages_section
      div(
        id:    'chat_messages',
        class: 'flex-1 min-h-0 overflow-y-auto space-y-4 pb-4',
        data:  { chat_target: 'messages', controller: 'autoscroll' }
      ) do
        @messages.empty? ? empty_state : render_history
      end
    end

    def empty_state
      div(class: 'flex flex-col items-center justify-center h-full text-center px-8 gap-3', data: { chat_target: 'emptyState' }) do
        div(class: 'w-16 h-16 bg-violet-100 rounded-full flex items-center justify-center') do
          render PhlexIcons::Lucide::Sparkles.new(class: 'w-8 h-8 text-violet-600')
        end
        p(class: 'font-medium text-slate-700') { t('chat.index.empty_title') }
        p(class: 'text-sm text-slate-500') { t('chat.index.empty_ex1') }
        p(class: 'text-sm text-slate-500') { t('chat.index.empty_ex2') }
      end
    end

    def render_history
      @messages.each do |message|
        if from_user?(message)
          user_bubble(message[:content], voice: message[:voice])
        else
          answer_bubble(message[:summary].presence || message[:content], message[:card])
        end
      end
    end

    def from_user?(message) = message[:role].to_s == 'user'

    def user_bubble(text, voice: false)
      div(class: 'flex justify-end') do
        div(class: 'bg-blue-600 text-white px-4 py-2.5 rounded-2xl rounded-tr-sm max-w-[80%] text-sm leading-relaxed') do
          if voice
            span(class: 'inline-flex items-center gap-1.5') do
              render PhlexIcons::Lucide::Mic.new(class: 'w-[13px] h-[13px] shrink-0 text-white/80')
              plain text
            end
          else
            plain text
          end
        end
      end
    end

    def question_chips
      div(class: 'flex gap-2 overflow-x-auto pb-2.5 -mx-1 px-1 lg:hidden') do
        CHIPS.each do |chip|
          question = t("chat.index.chips.#{chip}")
          button(
            type:  'button',
            class: 'flex-shrink-0 inline-flex items-center min-h-11 cursor-pointer',
            data:  { action: 'click->chat#ask', chat_question_param: question }
          ) do
            span(class: 'inline-flex items-center gap-1.5 rounded-full border border-violet-200 bg-violet-50 px-3 py-1.5 text-xs font-medium text-violet-700') do
              render PhlexIcons::Lucide::Sparkles.new(class: 'w-3 h-3')
              plain question
            end
          end
        end
      end
    end

    def input_section
      div(class: 'flex-shrink-0 pt-4 border-t border-slate-200 relative') do
        render Chat::VoiceNoticeComponent.new
        question_chips

        form_with(
          url:  chat_message_path,
          data: { loading_skip: true, action: 'submit->chat#send turbo:submit-start->chat#clearSentMessage turbo:submit-end->chat#clearInput' }
        ) do
          input(type: 'hidden', name: 'voice', value: '', data: { chat_target: 'voice', speech_target: 'voice' })

          div(class: 'flex gap-2 items-end') do
            div(class: 'flex-1 relative') do
              textarea(
                name:         'message',
                placeholder:  t('chat.index.placeholder'),
                rows:         1,
                autocomplete: 'off',
                class:        'block w-full px-4 py-3 pr-11 rounded-2xl border border-slate-300 focus:outline-none focus:ring-2 focus:ring-violet-500 focus:border-transparent resize-none text-sm bg-white',
                data:         { chat_target: 'input', speech_target: 'input', action: 'keydown.enter->chat#handleEnter' }
              )
              button(
                type:       'button',
                class:      'absolute right-2 bottom-[7px] w-8 h-8 rounded-full flex items-center justify-center text-slate-400 hover:text-violet-600 transition-colors cursor-pointer',
                aria_label: t('chat.index.btn_speak'),
                data:       { action: 'click->speech#open', speech_target: 'mic' }
              ) { render PhlexIcons::Lucide::Mic.new(class: 'w-[17px] h-[17px]') }
            end

            button(
              type:  'submit',
              class: 'flex items-center justify-center w-11 h-11 bg-violet-600 text-white rounded-full hover:bg-violet-700 active:scale-95 transition-all cursor-pointer flex-shrink-0',
              data:  { chat_target: 'submit' }
            ) { render PhlexIcons::Lucide::Send.new(class: 'w-4 h-4') }
          end
        end
      end
    end

    def ui_templates
      template(data: { chat_target: 'userTemplate' }) do
        div(class: 'flex justify-end') do
          div(class: 'bg-blue-600 text-white px-4 py-2.5 rounded-2xl rounded-tr-sm max-w-[80%] text-sm leading-relaxed') do
            span(class: 'inline-flex items-center gap-1.5') do
              render PhlexIcons::Lucide::Mic.new(
                class: 'hidden w-[13px] h-[13px] shrink-0 text-white/80',
                data:  { message_voice: '' }
              )
              span(data: { message_content: '' })
            end
          end
        end
      end

      template(data: { chat_target: 'typingTemplate' }) do
        div(id: 'chat_typing', class: 'flex items-start gap-2') do
          div(class: 'w-7 h-7 bg-violet-100 rounded-full flex items-center justify-center flex-shrink-0 mt-0.5') do
            render PhlexIcons::Lucide::Sparkles.new(class: 'w-4 h-4 text-violet-600')
          end
          div(class: 'bg-white border border-slate-200 px-4 py-3 rounded-2xl rounded-tl-sm shadow-sm flex items-center gap-1') do
            span(class: 'w-2 h-2 bg-slate-400 rounded-full animate-bounce', style: 'animation-delay: 0ms') { }
            span(class: 'w-2 h-2 bg-slate-400 rounded-full animate-bounce', style: 'animation-delay: 150ms') { }
            span(class: 'w-2 h-2 bg-slate-400 rounded-full animate-bounce', style: 'animation-delay: 300ms') { }
          end
        end
      end
    end
  end
end
