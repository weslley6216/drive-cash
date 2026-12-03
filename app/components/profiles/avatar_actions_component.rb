module Profiles
  class AvatarActionsComponent < ApplicationComponent
    include Phlex::Rails::Helpers::ButtonTo

    CAMERA_CLASSES = 'absolute -bottom-1 -right-1 w-8 h-8 rounded-full bg-white border border-slate-200 shadow-sm ' \
                      'flex items-center justify-center text-slate-600 cursor-pointer'

    def initialize(user:)
      @user = user
    end

    def view_template
      if @user.avatar.attached?
        with_photo
      else
        without_photo
      end
    end

    private

    def without_photo
      div(class: 'relative w-fit mx-auto') do
        label(for: 'avatar-input', aria_label: t('profiles.edit_view.choose_photo'), class: 'block rounded-full cursor-pointer') do
          render AvatarComponent.new(user: @user, size_classes: 'w-[84px] h-[84px] text-3xl font-bold')
        end
        label(for: 'avatar-input', aria_label: t('profiles.edit_view.change_photo'), class: CAMERA_CLASSES) do
          render PhlexIcons::Lucide::Camera.new(class: 'w-[15px] h-[15px]')
        end
      end
    end

    def with_photo
      div(class: 'relative w-fit mx-auto', data: { controller: 'filter-popover', action: 'click@window->filter-popover#closeOnOutsideClick' }) do
        button(type: 'button', aria_label: t('profiles.edit_view.photo_actions'), class: 'block rounded-full', data: { action: 'filter-popover#toggle' }) do
          render AvatarComponent.new(user: @user, size_classes: 'w-[84px] h-[84px] text-3xl font-bold')
        end
        button(type: 'button', aria_label: t('profiles.edit_view.change_photo'), class: CAMERA_CLASSES, data: { action: 'filter-popover#toggle' }) do
          render PhlexIcons::Lucide::Camera.new(class: 'w-[15px] h-[15px]')
        end
        panels
      end
    end

    def panels
      div(class: 'hidden', data: { filter_popover_target: 'panel' }) do
        sheet
        popover
      end
    end

    def sheet
      div(class: 'fixed inset-0 z-[60] flex flex-col justify-end lg:hidden') do
        div(class: 'absolute inset-0 bg-slate-900/40', data: { action: 'filter-popover#toggle' })
        div(role: 'dialog', aria_label: t('profiles.edit_view.photo_actions_title'), class: 'relative bg-slate-50 rounded-t-3xl px-5 pt-3 pb-8 shadow-2xl') do
          div(class: 'w-10 h-1 rounded-full bg-slate-300 mx-auto mb-4')
          p(class: 'text-base font-bold text-slate-900 mb-3') { t('profiles.edit_view.photo_actions_title') }
          div(class: 'bg-white rounded-2xl border border-slate-100 divide-y divide-slate-100 overflow-hidden') do
            sheet_change_option
            remove_button('w-full h-14 flex items-center gap-3 px-4 text-sm font-medium text-red-600 cursor-pointer', icon_classes: 'w-[18px] h-[18px]')
          end
          button(type: 'button', class: 'mt-3 w-full h-12 rounded-xl border border-slate-200 bg-white text-sm font-semibold text-slate-600 cursor-pointer',
                 data: { action: 'filter-popover#toggle' }) { t('profiles.edit_view.cancel') }
        end
      end
    end

    def popover
      div(role: 'menu', class: 'hidden lg:block absolute left-1/2 top-full mt-2 -translate-x-1/2 z-30 w-52 bg-white rounded-xl border border-slate-200 shadow-xl p-1.5') do
        popover_change_option
        remove_button('w-full h-10 flex items-center gap-2.5 px-3 rounded-lg text-sm font-medium text-red-600 hover:bg-red-50 cursor-pointer', icon_classes: 'w-4 h-4')
      end
    end

    def sheet_change_option
      label(for: 'avatar-input', class: 'w-full h-14 flex items-center gap-3 px-4 text-sm font-medium text-slate-800 cursor-pointer', data: { action: 'filter-popover#toggle' }) do
        render PhlexIcons::Lucide::Camera.new(class: 'w-[18px] h-[18px] text-slate-500')
        plain t('profiles.edit_view.change_photo')
      end
    end

    def popover_change_option
      label(for: 'avatar-input', class: 'w-full h-10 flex items-center gap-2.5 px-3 rounded-lg text-sm font-medium text-slate-700 hover:bg-slate-50 cursor-pointer') do
        render PhlexIcons::Lucide::Camera.new(class: 'w-4 h-4 text-slate-500')
        plain t('profiles.edit_view.change_photo')
      end
    end

    def remove_button(classes, icon_classes:)
      button_to(helpers.profile_avatar_path, { method: :delete, class: classes }) do
        render PhlexIcons::Lucide::Trash2.new(class: icon_classes)
        plain t('profiles.edit_view.remove_photo')
      end
    end
  end
end
