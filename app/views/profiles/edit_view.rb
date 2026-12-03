module Profiles
  class EditView < ApplicationView
    include TopbarStyles

    SAVE_STATE_CLASSES = { idle: 'bg-blue-600 enabled:hover:bg-blue-700 disabled:bg-slate-200 disabled:text-slate-400 disabled:shadow-none disabled:cursor-not-allowed', saving: 'bg-blue-600/80', saved: 'bg-emerald-500' }.freeze

    def initialize(user:, reauthenticated:, unread_count:, saved: false)
      @user = user
      @reauthenticated = reauthenticated
      @unread_count = unread_count
      @saved = saved
    end

    def view_template
      render LayoutComponent.new(title: t('.title'), sidebar_nav: :more) do
        render ScreenComponent.new do |screen|
          screen.with_header do
            mobile_header
            desktop_topbar
          end
          screen.with_content do
            fields_card
          end
        end
      end
    end

    private

    def desktop_topbar
      render DesktopTopbarComponent.new(title: t('.heading'), subtitle: t('.desktop_subtitle'), unread_count: @unread_count) do |topbar|
        topbar.with_actions { div(class: 'w-[220px]') { save_button } }
      end
    end

    def fields_card
      div(class: 'space-y-6 lg:max-w-xl lg:bg-white lg:rounded-2xl lg:border lg:border-slate-200 lg:p-8') do
        avatar
        form_with(model: @user, url: helpers.profile_path, method: :patch, id: 'profile-form', class: 'contents', multipart: true, data: { loading_skip: '' }) do |form|
          identity_fields(form)
          security_section(form)
          mobile_cta
        end
      end
    end

    def mobile_header
      div(class: "#{PHONE_BAR} flex items-start gap-2 lg:hidden") do
        link_to(helpers.account_path, class: 'p-1 -ml-1 mt-0.5 text-slate-500') do
          render PhlexIcons::Lucide::ArrowLeft.new(class: 'w-[22px] h-[22px]')
        end
        h1(class: 'text-xl font-bold text-slate-900') { t('.heading') }
      end
    end

    def avatar
      div(class: class_names('pt-2 lg:pt-0', ('pb-6' if @user.errors[:avatar].any?)),
          data:  { controller:                       'avatar-crop avatar-draft',
                   action:                           'avatar-crop:cropped->avatar-draft#preview avatar-crop:unreadable->avatar-draft#reject avatar-crop:cancelled->avatar-draft#restore',
                   avatar_draft_remove_label_value:  t('.remove_photo'),
                   avatar_draft_discard_label_value: t('.discard_preview'),
                   avatar_draft_invalid_type_value:  @user.errors.full_message(:avatar, @user.errors.generate_message(:avatar, :content_type_invalid)) }) do
        render Profiles::AvatarActionsComponent.new(user: @user)
        input(type: 'file', id: 'avatar-input', name: 'user[avatar]', form: 'profile-form',
              accept: User::AVATAR_CONTENT_TYPES.join(','), class: 'sr-only', aria_label: t('.change_photo'),
              data: { avatar_crop_target: 'input', avatar_draft_target: 'input', saved_value: '', action: 'change->avatar-crop#open' })
        input(type: 'hidden', name: 'user[remove_avatar]', value: '', form: 'profile-form', autocomplete: 'off',
              data: { avatar_draft_target: 'removal', saved_value: '' })
        render Profiles::AvatarCropComponent.new
      end
    end

    def identity_fields(form)
      div(class: 'space-y-4') do
        profile_field(form, :name, label: t('.name'))
        email_field(form)
        profile_field(form, :phone, label: t('.phone'), type: 'tel')
      end
    end

    def email_field(form)
      return managed_email if @user.provider.present?
      return profile_field(form, :email_address, label: t('.email'), type: 'email') if @reauthenticated

      reauth_locked(label: t('.email'), prompt: t('.email_locked'), value: @user.email_address)
    end

    def managed_email
      div do
        plain_label(t('.email'))
        div(class: 'rounded-xl border border-slate-200 bg-slate-50 px-4 py-3') do
          p(class: 'text-sm text-slate-700 truncate') { @user.email_address }
          p(class: 'flex items-center gap-1.5 text-xs text-slate-500 mt-2') do
            render PhlexIcons::Lucide::Shield.new(class: 'w-[13px] h-[13px] flex-shrink-0')
            plain t('.email_managed')
          end
        end
      end
    end

    def security_section(form)
      return if @user.provider.present?

      div do
        p(class: 'text-xs font-semibold text-slate-400 uppercase tracking-wider mb-2 px-1') { t('.security') }
        @reauthenticated ? password_fields(form) : reauth_locked(label: t('.change_password'), prompt: t('.password_locked'))
      end
    end

    def password_fields(form)
      div(class: 'space-y-4') do
        p(class: 'text-xs text-slate-500') { t('.change_password_hint') }
        password_field(form, :password, label: t('.new_password'))
        password_field(form, :password_confirmation, label: t('.confirm_password'))
      end
    end

    def profile_field(form, attribute, label:, type: 'text')
      error = @user.errors[attribute].first
      div do
        field_label(form, attribute, label)
        render form.text_field(attribute, type: type, class: field_input_classes(error), data: { saved_value: @user.attribute_in_database(attribute).to_s })
        field_error(error)
      end
    end

    def password_field(form, attribute, label:)
      error = @user.errors[attribute].first
      div do
        field_label(form, attribute, label)
        render form.password_field(attribute, autocomplete: 'new-password', class: field_input_classes(error), data: { saved_value: '' })
        field_error(error)
      end
    end

    def reauth_locked(label:, prompt:, value: nil)
      div do
        plain_label(label)
        div(class: 'rounded-xl border border-slate-200 bg-slate-50 px-4 py-3') do
          p(class: 'text-sm text-slate-700 truncate') { value } if value
          link_to(helpers.new_reauthentication_path, class: "flex items-center gap-1.5 text-xs font-semibold text-blue-600 hover:underline #{'mt-2' if value}") do
            render PhlexIcons::Lucide::Shield.new(class: 'w-[13px] h-[13px] flex-shrink-0')
            plain prompt
          end
        end
      end
    end

    def field_label(form, attribute, label)
      label(class: 'block text-xs font-semibold text-slate-500 uppercase tracking-wider mb-1.5', for: form.field_id(attribute)) { label }
    end

    def plain_label(text)
      label(class: 'block text-xs font-semibold text-slate-500 uppercase tracking-wider mb-1.5') { text }
    end

    def field_input_classes(error)
      state = error ? 'border-red-300 focus:ring-red-200' : 'border-slate-200 focus:ring-blue-200 focus:border-blue-400'
      "w-full rounded-xl border bg-white px-4 py-3 text-sm text-slate-800 outline-none focus:ring-2 #{state}"
    end

    def field_error(error)
      return unless error

      p(class: 'flex items-center gap-1.5 text-xs text-red-600 mt-1.5') do
        render PhlexIcons::Lucide::TriangleAlert.new(class: 'w-[13px] h-[13px] flex-shrink-0')
        plain error
      end
    end

    def mobile_cta
      div(class: 'fixed bottom-0 left-0 right-0 px-5 pt-3 pb-7 border-t border-slate-100 bg-white lg:hidden') do
        save_button
      end
    end

    def save_button
      state = @saved ? :saved : :idle
      div(class: 'contents', data: { controller: 'save-state', action: 'submit@document->save-state#start turbo:submit-end@document->save-state#finish input@document->save-state#refresh', save_state_state_value: state }) do
        save_state_button(:idle, state) { plain t('.save') }
        save_state_button(:saving, state) do
          span(class: 'w-4 h-4 border-2 border-white/40 border-t-white rounded-full inline-block animate-spin')
          plain t('.saving')
        end
        save_state_button(:saved, state) do
          render PhlexIcons::Lucide::Check.new(class: 'w-[17px] h-[17px]', 'stroke-width': '2.6')
          plain t('.saved')
        end
      end
    end

    def save_state_button(target, state, &block)
      button(type: 'submit', form: 'profile-form', hidden: state != target, disabled: target == :saving,
             class: "w-full rounded-xl py-3.5 text-sm font-bold text-white flex items-center justify-center gap-2 shadow-sm cursor-pointer #{SAVE_STATE_CLASSES[target]}",
             data:  { save_state_target: target.to_s }, &block)
    end
  end
end
