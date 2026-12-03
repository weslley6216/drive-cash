module Profiles
  class AvatarActionsComponent < ApplicationComponent
    include Phlex::Rails::Helpers::ButtonTo

    BADGE_CLASSES = 'rounded-full bg-white border border-slate-200 shadow-sm flex items-center justify-center cursor-pointer'.freeze

    def initialize(user:)
      @user = user
    end

    def view_template
      div(class: 'relative w-fit mx-auto') do
        label(for: 'avatar-input', aria_label: t('profiles.edit_view.choose_photo'), class: 'block rounded-full cursor-pointer') do
          render AvatarComponent.new(user: @user, size_classes: 'w-[84px] h-[84px] text-3xl font-bold')
        end
        label(for: 'avatar-input', aria_label: t('profiles.edit_view.change_photo'), class: "absolute -bottom-1 -right-1 w-8 h-8 text-slate-600 #{BADGE_CLASSES}") do
          render PhlexIcons::Lucide::Camera.new(class: 'w-[15px] h-[15px]')
        end
        remove_button if @user.avatar.attached?
      end
    end

    private

    def remove_button
      button_to(helpers.profile_avatar_path, { method: :delete, form_class: 'absolute -top-1 -right-1',
                                                aria: { label: t('profiles.edit_view.remove_photo') }, class: "w-7 h-7 text-slate-500 #{BADGE_CLASSES}" }) do
        render PhlexIcons::Lucide::X.new(class: 'w-[14px] h-[14px]', 'stroke-width': '2.4')
      end
    end
  end
end
