module Profiles
  class AvatarCropComponent < ApplicationComponent
    def view_template
      div(class: 'fixed inset-0 z-[60] hidden lg:bg-slate-900/40 lg:items-center lg:justify-center', data: { avatar_crop_target: 'overlay' }) do
        panel
      end
    end

    private

    def panel
      div(role: 'dialog', aria_modal: 'true', aria_label: t('profiles.edit_view.crop_title'),
          class: 'w-full h-full flex flex-col bg-slate-950 text-white safe-top ' \
                 'lg:h-auto lg:w-[400px] lg:bg-white lg:text-slate-900 lg:rounded-2xl lg:shadow-2xl lg:overflow-hidden') do
        header
        area
        zoom_controls
        actions
      end
    end

    def header
      div(class: 'px-5 pt-3 pb-4 text-center lg:flex lg:items-center lg:justify-between lg:px-6 lg:pt-5 lg:pb-4 lg:text-left') do
        div do
          p(class: 'text-base font-bold') { t('profiles.edit_view.crop_title') }
          p(class: 'text-xs text-white/60 mt-1 lg:hidden') { t('profiles.edit_view.crop_hint_phone') }
          p(class: 'hidden lg:block text-xs text-slate-500 mt-0.5') { t('profiles.edit_view.crop_hint_desktop') }
        end
        button(type: 'button', aria_label: t('profiles.edit_view.close'),
               class: 'hidden lg:flex w-8 h-8 rounded-full items-center justify-center text-slate-400 hover:bg-slate-100',
               data: { action: 'avatar-crop#cancel' }) do
          render PhlexIcons::Lucide::X.new(class: 'w-[18px] h-[18px]')
        end
      end
    end

    def area
      div(class: 'flex-1 flex items-center justify-center lg:flex-none') do
        div(class: 'relative w-full aspect-square overflow-hidden bg-slate-800 touch-none select-none',
            data:  { avatar_crop_target: 'area',
                     action:             'pointerdown->avatar-crop#grab pointermove->avatar-crop#drag pointerup->avatar-crop#release pointercancel->avatar-crop#release' }) do
          img(alt: '', draggable: 'false', class: 'absolute left-1/2 top-1/2 max-w-none pointer-events-none', data: { avatar_crop_target: 'image' })
          div(class: 'absolute left-1/2 top-1/2 -translate-x-1/2 -translate-y-1/2 w-[78%] h-[78%] rounded-full border-2 border-white/90 ' \
                     'shadow-[0_0_0_9999px_rgba(15,23,42,.62)] pointer-events-none',
              data:  { avatar_crop_target: 'mask' })
        end
      end
    end

    def zoom_controls
      div(class: 'px-5 pt-4 lg:px-6') do
        div(class: 'flex items-center gap-3') do
          button(type: 'button', aria_label: t('profiles.edit_view.zoom_out'), class: 'w-11 h-11 flex items-center justify-center text-white/70 lg:text-slate-500',
                 data: { action: 'avatar-crop#zoomOut' }) do
            render PhlexIcons::Lucide::Minus.new(class: 'w-[18px] h-[18px]')
          end
          input(type: 'range', min: '0', max: '100', value: '0', aria_label: t('profiles.edit_view.zoom'), class: 'flex-1 accent-blue-600',
                data: { avatar_crop_target: 'zoom', action: 'input->avatar-crop#zoom' })
          button(type: 'button', aria_label: t('profiles.edit_view.zoom_in'), class: 'w-11 h-11 flex items-center justify-center text-white/70 lg:text-slate-500',
                 data: { action: 'avatar-crop#zoomIn' }) do
            render PhlexIcons::Lucide::Plus.new(class: 'w-[18px] h-[18px]')
          end
        end
      end
    end

    def actions
      div(class: 'grid grid-cols-2 gap-2 px-5 pt-4 pb-9 lg:flex lg:justify-end lg:px-6 lg:py-4') do
        button(type:  'button',
               class: 'h-12 rounded-xl border border-white/20 text-sm font-semibold text-white ' \
                      'lg:h-10 lg:px-4 lg:rounded-lg lg:border-slate-200 lg:bg-white lg:text-slate-600',
               data:  { action: 'avatar-crop#cancel' }) { t('profiles.edit_view.cancel') }
        use_button
      end
    end

    def use_button
      button(type:  'button',
             class: 'h-12 rounded-xl lg:h-10 lg:px-5 lg:rounded-lg lg:min-w-[120px] bg-blue-600 hover:bg-blue-700 text-white text-sm font-semibold ' \
                    'flex items-center justify-center gap-2',
             data:  { avatar_crop_target: 'use', action: 'avatar-crop#confirm' }) do
        span(data: { avatar_crop_target: 'useLabel' }) { t('profiles.edit_view.use_photo') }
        span(class: 'hidden items-center gap-2', data: { avatar_crop_target: 'uploadingLabel' }) do
          span(class: 'w-4 h-4 border-2 border-white/40 border-t-white rounded-full inline-block animate-spin')
          plain t('profiles.edit_view.uploading')
        end
      end
    end
  end
end
