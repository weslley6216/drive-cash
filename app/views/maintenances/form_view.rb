module Maintenances
  class FormView < ApplicationView
    include MaintenancePalette

    def initialize(maintenance:)
      @maintenance = maintenance
    end

    def view_template
      turbo_frame_tag 'modal' do
        div(class: 'fixed inset-0 z-50 flex flex-col bg-gradient-to-br from-slate-50 to-slate-100 lg:items-center lg:justify-center lg:bg-none lg:bg-slate-900/40',
            data:  { controller: 'modal maintenance-suggestion', action: 'mousedown->modal#handleBackgroundClick' }) do
          div(id: 'maintenance-form', class: 'flex-1 overflow-y-auto lg:flex-none lg:w-[560px] lg:max-h-[92%] lg:bg-slate-50 lg:rounded-2xl lg:shadow-2xl') do
            mobile_header
            desktop_header
            render_form
          end
        end
      end
    end

    private

    def vehicle = @maintenance.vehicle

    def delimited(value) = helpers.number_with_delimiter(value, delimiter: '.')

    def vehicle_subtitle
      t('vehicle.subtitle', brand: vehicle.brand, vehicle_model: vehicle.vehicle_model, year: vehicle.year)
    end

    def title_text
      @maintenance.persisted? ? t('maintenances.form.title_edit') : t('maintenances.form.title_new')
    end

    def mobile_subtitle
      @maintenance.persisted? ? @maintenance.name : vehicle_subtitle
    end

    def desktop_subtitle
      t('maintenances.form.desktop_subtitle', vehicle: vehicle_subtitle, km: delimited(vehicle.odometer_km))
    end

    def form_url
      @maintenance.persisted? ? helpers.maintenance_path(@maintenance) : helpers.maintenances_path
    end

    def form_method
      @maintenance.persisted? ? :patch : :post
    end

    def mobile_header
      div(class: 'lg:hidden flex items-start gap-2 px-5 pt-2 pb-3') do
        button(type: 'button', data: { action: 'modal#close' }, class: 'p-1 -ml-1 mt-0.5 text-slate-500') do
          render PhlexIcons::Lucide::ArrowLeft.new(class: 'w-[22px] h-[22px]')
        end
        div(class: 'min-w-0') do
          h1(class: 'text-2xl font-bold text-slate-800 leading-tight') { title_text }
          p(class: 'text-sm text-slate-500 mt-0.5') { mobile_subtitle }
        end
      end
    end

    def desktop_header
      div(class: 'hidden lg:flex items-start justify-between gap-3 px-6 pt-5 pb-4 border-b border-slate-200') do
        div do
          h2(class: 'text-lg font-bold text-slate-900') { title_text }
          p(class: 'text-xs text-slate-500 mt-0.5') { desktop_subtitle }
        end
        button(type: 'button', data: { action: 'modal#close' }, class: 'w-8 h-8 rounded-full flex items-center justify-center text-slate-400') do
          render PhlexIcons::Lucide::X.new(class: 'w-[18px] h-[18px]')
        end
      end
    end

    def render_form
      form_with(model: @maintenance, url: form_url, method: form_method, class: 'group space-y-4 px-5 pb-10 lg:space-y-5 lg:px-6 lg:py-5') do |form|
        suggestions_block unless @maintenance.persisted?
        name_field(form)
        kind_field(form)
        div(class: 'space-y-4 lg:space-y-0 lg:grid lg:grid-cols-2 lg:gap-4') do
          interval_field(form)
          last_done_km_field(form)
        end
        estimated_cost_field(form)
        footer
      end
    end

    def suggestions_block
      div do
        p(class: 'text-xs font-semibold text-slate-600 mb-2') { t('maintenances.form.suggestions') }
        div(class: 'flex flex-wrap gap-2') do
          Maintenances::Suggestions.all.each { |suggestion| suggestion_button(suggestion) }
        end
      end
    end

    def suggestion_button(suggestion)
      button(type: 'button', aria_pressed: 'false',
             class: 'inline-flex items-center gap-1.5 rounded-full border px-3 py-1.5 text-xs font-medium bg-white border-slate-200 text-slate-600 aria-pressed:bg-blue-50 aria-pressed:border-blue-300 aria-pressed:text-blue-700',
             data:  { maintenance_suggestion_target:         'suggestion',
                      action:                                'maintenance-suggestion#pick',
                      maintenance_suggestion_name_param:     suggestion.name,
                      maintenance_suggestion_kind_param:     suggestion.kind,
                      maintenance_suggestion_interval_param: suggestion.interval_km }) do
        render maintenance_icon(suggestion.kind).new(class: 'w-[13px] h-[13px]')
        plain suggestion.name
      end
    end

    def name_error_message
      (@maintenance.errors[:name] + @maintenance.errors[:name_key]).first
    end

    def name_box_classes
      base = 'mt-1.5 flex items-center rounded-xl border bg-white px-3.5 h-12 focus-within:border-blue-500 focus-within:ring-2 focus-within:ring-blue-100'
      name_error_message.present? ? "#{base} border-red-400 ring-2 ring-red-100" : "#{base} border-slate-200"
    end

    def name_field(form)
      div do
        label(for: 'maintenance_name', class: 'text-xs font-semibold text-slate-600') { t('maintenances.form.labels.name') }
        div(class: name_box_classes) do
          render form.text_field(:name,
                                 required:    true,
                                 maxlength:   Maintenance::MAX_NAME_LENGTH,
                                 placeholder: t('maintenances.form.placeholders.name'),
                                 class:       'flex-1 text-base font-semibold text-slate-800 border-0 p-0 bg-transparent placeholder:font-normal placeholder:text-slate-400 focus:outline-none focus:ring-0',
                                 data:        { maintenance_suggestion_target: 'name' })
        end
        name_error
      end
    end

    def name_error
      p(class: "text-xs text-red-600 mt-1.5 flex items-start gap-1 #{'hidden' if name_error_message.blank?}") do
        render PhlexIcons::Lucide::TriangleAlert.new(class: 'w-[13px] h-[13px] mt-px flex-shrink-0')
        span { name_error_message }
      end
    end

    def kind_field(form)
      div do
        p(class: 'text-xs font-semibold text-slate-600 mb-1.5') { t('maintenances.form.kind') }
        div(class: 'grid gap-2 grid-cols-3 lg:grid-cols-6') do
          Maintenance::KINDS.each { |kind| kind_chip(form, kind) }
        end
      end
    end

    def kind_chip(form, kind)
      label(class: 'flex flex-col items-center gap-1 rounded-xl border py-2.5 text-xs font-medium bg-white border-slate-200 text-slate-600 cursor-pointer has-checked:bg-blue-50 has-checked:border-blue-500 has-checked:text-blue-700 has-checked:ring-1 has-checked:ring-blue-500') do
        render form.radio_button(:kind, kind, class: 'sr-only', required: true, data: { maintenance_suggestion_target: 'kind' })
        render maintenance_icon(kind).new(class: 'w-[18px] h-[18px]')
        plain t("maintenances.kinds.#{kind}")
      end
    end

    def integer_display_field(form, attribute, id:, placeholder:, suggestion_target: nil)
      raw_value = @maintenance.public_send(attribute)
      data = { integer_field_target: 'display', action: 'input->integer-field#format' }
      data[:maintenance_suggestion_target] = suggestion_target if suggestion_target

      div(class: 'mt-1.5 flex items-center rounded-xl border border-slate-200 bg-white px-3.5 h-12 focus-within:border-blue-500 focus-within:ring-2 focus-within:ring-blue-100',
          data:  { controller: 'integer-field' }) do
        input(type: 'text', id: id, inputmode: 'numeric', autocomplete: 'off', required: true, placeholder: placeholder,
              class: 'flex-1 text-base font-semibold text-slate-800 tabular-nums border-0 p-0 bg-transparent placeholder:font-normal placeholder:text-slate-400 focus:outline-none focus:ring-0',
              data:  data)
        render form.hidden_field(attribute, value: raw_value, data: { integer_field_target: 'input' })
        span(class: 'text-sm text-slate-400') { 'km' }
      end
    end

    def interval_field(form)
      div do
        label(for: 'maintenance_interval_km_display', class: 'text-xs font-semibold text-slate-600') { t('maintenances.form.labels.interval_km') }
        integer_display_field(form, :interval_km, id: 'maintenance_interval_km_display', placeholder: '10.000', suggestion_target: 'interval')
        interval_help
      end
    end

    def interval_help
      p(class: 'text-xs text-slate-500 mt-1.5 hidden', data: { maintenance_suggestion_target: 'help' }) { t('maintenances.form.help.suggested') }
    end

    def last_done_km_field(form)
      div do
        label(for: 'maintenance_last_done_km_display', class: 'text-xs font-semibold text-slate-600') { t('maintenances.form.labels.last_done_km') }
        integer_display_field(form, :last_done_km, id: 'maintenance_last_done_km_display', placeholder: delimited(vehicle.odometer_km))
        p(class: 'text-xs text-slate-500 mt-1.5') { last_done_km_help }
      end
    end

    def last_done_km_help
      @maintenance.persisted? ? t('maintenances.form.help.last_done_km') : t('maintenances.form.help.odometer', km: delimited(vehicle.odometer_km))
    end

    def estimated_cost_field(form)
      div do
        label(for: 'maintenance_estimated_cost_display', class: 'text-xs font-semibold text-slate-600') { t('maintenances.form.labels.estimated_cost') }
        div(class: 'mt-1.5 flex items-center rounded-xl border border-slate-200 bg-white px-3.5 h-12 focus-within:border-blue-500 focus-within:ring-2 focus-within:ring-blue-100',
            data:  { controller: 'money-field' }) do
          input(type: 'text', id: 'maintenance_estimated_cost_display', inputmode: 'numeric', autocomplete: 'off', placeholder: 'R$ 0,00',
                class: 'flex-1 text-base font-semibold text-slate-800 tabular-nums border-0 p-0 bg-transparent placeholder:font-normal placeholder:text-slate-400 focus:outline-none focus:ring-0',
                data:  { money_field_target: 'display', action: 'input->money-field#format' })
          render form.hidden_field(:estimated_cost, value: @maintenance.estimated_cost, data: { money_field_target: 'input' })
        end
        p(class: 'text-xs text-slate-500 mt-1.5') { t('maintenances.form.help.estimated_cost') }
      end
    end

    def footer
      div(class: 'flex flex-col gap-2 mt-6 lg:flex-row lg:items-center lg:justify-between lg:gap-2 lg:mt-0 lg:-mx-6 lg:px-6 lg:py-4 lg:border-t lg:border-slate-200') do
        if @maintenance.persisted?
          remove_button
        else
          div(class: 'order-2 lg:order-1')
        end
        div(class: 'order-1 lg:order-2 lg:flex lg:gap-2') do
          cancel_button
          save_button
        end
      end
    end

    def cancel_button
      button(type: 'button', data: { action: 'modal#close' },
             class: 'hidden lg:flex px-4 h-10 rounded-lg border border-slate-200 bg-white text-sm font-semibold text-slate-600') do
        t('maintenances.form.buttons.cancel')
      end
    end

    def save_button
      button(type:  'submit',
             class: 'w-full h-12 rounded-xl text-white text-sm font-semibold bg-blue-600 group-invalid:bg-blue-300 lg:w-auto lg:px-5 lg:h-10 lg:rounded-lg',
             data:  { turbo_submits_with: t('maintenances.form.buttons.saving') }) do
        t('maintenances.form.buttons.save')
      end
    end

    def remove_button
      div(class: 'order-2 lg:order-1') do
        render ConfirmActionComponent.new(
          title:         t('maintenances.form.remove_confirm'),
          icon:          PhlexIcons::Lucide::Trash2,
          confirm_path:  helpers.maintenance_path(@maintenance),
          confirm_label: t('maintenances.form.remove'),
          cancel_label:  t('maintenances.form.buttons.cancel'),
          description:   t('maintenances.form.remove_description')
        ) do
          button(type:  'button',
                 class: 'w-full h-11 rounded-xl text-sm font-semibold text-red-600 flex items-center justify-center gap-1.5 lg:w-auto lg:h-10 lg:px-3 lg:rounded-lg lg:justify-start',
                 data:  { action: 'click->confirm-action#open' }) do
            render PhlexIcons::Lucide::Trash2.new(class: 'w-[15px] h-[15px]')
            plain t('maintenances.form.remove')
          end
        end
      end
    end
  end
end
