module Profiles
  class AvatarActionsComponent < ApplicationComponent
    BADGE_CLASSES = 'rounded-full bg-white border border-slate-200 shadow-sm flex items-center justify-center cursor-pointer'.freeze
    CAPTION_CLASSES = 'absolute left-1/2 -translate-x-1/2 top-full mt-3 whitespace-nowrap text-xs font-medium text-blue-600'.freeze

    def initialize(user:)
      @user = user
    end

    def view_template
      div(class: 'relative w-fit mx-auto') do
        label(for: 'avatar-input', aria_label: t('profiles.edit_view.choose_photo'), class: 'block rounded-full cursor-pointer') do
          span(class: 'block', data: { avatar_draft_target: 'saved' }) { render AvatarComponent.new(user: @user, size_classes: 'w-[84px] h-[84px] text-3xl font-bold') }
          initial if @user.avatar_persisted?
          preview
        end
        label(for: 'avatar-input', aria_label: t('profiles.edit_view.change_photo'), class: "absolute -bottom-1 -right-1 w-8 h-8 text-slate-600 #{BADGE_CLASSES}") do
          render PhlexIcons::Lucide::Camera.new(class: 'w-[15px] h-[15px]')
        end
        remove_button
        new_caption
        removed_caption
        error_message
      end
    end

    private

    def initial
      span(class: 'block', hidden: true, data: { avatar_draft_target: 'initial' }) do
        render AvatarComponent.new(user: @user, size_classes: 'w-[84px] h-[84px] text-3xl font-bold', photo: false)
      end
    end

    def preview
      img(hidden: true, alt: '', data: { avatar_draft_target: 'preview' },
          class: 'w-[84px] h-[84px] rounded-full object-cover ring-2 ring-blue-500 ring-offset-2')
    end

    def remove_button
      button(type: 'button', hidden: !@user.avatar_persisted?, aria_label: t('profiles.edit_view.remove_photo'),
             class: "absolute -top-1 -right-1 w-7 h-7 text-slate-500 #{BADGE_CLASSES}",
             data:  { avatar_draft_target: 'remove', action: 'avatar-draft#dismiss' }) do
        render PhlexIcons::Lucide::X.new(class: 'w-[14px] h-[14px]', 'stroke-width': '2.4')
      end
    end

    def new_caption
      p(hidden: true, class: CAPTION_CLASSES, data: { avatar_draft_target: 'newCaption' }) { t('profiles.edit_view.new_photo_pending') }
    end

    def removed_caption
      p(hidden: true, class: CAPTION_CLASSES, data: { avatar_draft_target: 'removedCaption' }) { t('profiles.edit_view.photo_removal_pending') }
    end

    def error_message
      p(hidden: error.nil?, data: { avatar_draft_target: 'error' },
        class: 'absolute left-1/2 -translate-x-1/2 top-full mt-3 whitespace-nowrap flex items-center gap-1.5 text-xs text-red-600') do
        render PhlexIcons::Lucide::TriangleAlert.new(class: 'w-[13px] h-[13px]')
        span(data: { avatar_draft_target: 'errorText' }) { error }
      end
    end

    def error = @user.errors.full_messages_for(:avatar).first
  end
end
