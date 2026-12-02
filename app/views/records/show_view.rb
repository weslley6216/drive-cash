module Records
  class ShowView < ApplicationView
    def initialize(detail:, context: {}, back_path: nil)
      @detail = detail
      context ||= {}
      @context = { year: context[:year], month: context[:month] }.compact
      @back_path = back_path
    end

    def view_template
      turbo_frame_tag 'modal' do
        div(class: 'fixed inset-0 z-50 flex flex-col justify-end bg-slate-900/40 lg:items-center lg:justify-center',
            data:  { controller: 'modal', action: 'mousedown->modal#handleBackgroundClick' }) do
          div(class: 'relative bg-slate-50 rounded-t-3xl px-5 pt-3 pb-8 shadow-2xl lg:rounded-2xl lg:w-[440px] lg:p-0') do
            div(class: 'w-10 h-1 rounded-full bg-slate-300 mx-auto mb-4 lg:hidden')
            header
            div(class: 'lg:px-6 lg:py-5') { render Records::DetailBodyComponent.new(detail: @detail) }
            actions
          end
        end
      end
    end

    private

    def record_route(route) = public_send(route, @detail.record, context: @context.presence)

    def header
      div(class: 'flex items-center gap-2 lg:px-6 lg:pt-5 lg:pb-4 lg:border-b lg:border-slate-200') do
        back_link if @back_path
        h2(class: 'hidden lg:block flex-1 text-base font-bold text-slate-900') { t('records.show_view.title') }
        button(type:  'button',
               data:  { action: 'modal#close' },
               class: 'hidden lg:flex ml-auto w-8 h-8 rounded-full items-center justify-center text-slate-400 hover:bg-slate-100',
               aria:  { label: t('records.show_view.close') }) do
          render PhlexIcons::Lucide::X.new(class: 'w-[18px] h-[18px]')
        end
      end
    end

    def back_link
      link_to(@back_path,
              data:  { turbo_frame: 'modal' },
              class: 'text-slate-400 hover:text-slate-600 transition-colors p-2 -ml-2 rounded-full hover:bg-slate-100',
              aria:  { label: t('records.show_view.back') },
              title: t('records.show_view.back')) do
        render PhlexIcons::Lucide::ArrowLeft.new(class: 'w-5 h-5')
      end
    end

    def actions
      div(class: 'grid grid-cols-2 gap-2 mt-5 lg:flex lg:items-center lg:justify-between lg:mt-0 lg:px-6 lg:py-4 lg:border-t lg:border-slate-200') do
        delete_action
        link_to(record_route(@detail.edit_route),
                data:  { turbo_frame: 'modal' },
                class: 'h-12 rounded-xl bg-blue-600 text-white text-sm font-semibold flex items-center justify-center gap-1.5 ' \
                       'lg:h-10 lg:px-5 lg:rounded-lg lg:hover:bg-blue-700') do
          render PhlexIcons::Lucide::Pencil.new(class: 'w-[15px] h-[15px]')
          plain t('records.show_view.edit')
        end
      end
    end

    def delete_action
      render ConfirmActionComponent.new(
        title:          t('records.edit_view.confirm_title'),
        icon:           PhlexIcons::Lucide::Trash2,
        confirm_path:   record_route(@detail.destroy_route),
        confirm_method: :delete,
        confirm_label:  t('records.edit_view.delete_confirm'),
        cancel_label:   t('records.new_view.cancel'),
        description:    t('records.edit_view.confirm_description')
      ) { delete_trigger }
    end

    def delete_trigger
      button(type:  'button',
             data:  { action: 'click->confirm-action#open' },
             class: 'w-full h-12 rounded-xl border border-slate-200 bg-white text-sm font-semibold text-red-600 flex items-center justify-center gap-1.5 ' \
                    'cursor-pointer lg:w-auto lg:h-10 lg:px-3 lg:rounded-lg lg:border-0 lg:bg-transparent lg:hover:bg-red-50') do
        render PhlexIcons::Lucide::Trash2.new(class: 'w-[15px] h-[15px]')
        plain t('records.show_view.delete')
      end
    end
  end
end
