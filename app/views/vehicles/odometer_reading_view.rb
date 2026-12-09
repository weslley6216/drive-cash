module Vehicles
  class OdometerReadingView < ApplicationView
    def initialize(vehicle:, attempted: false, reading_km: nil)
      @vehicle = vehicle
      @attempted = attempted
      @reading_km = reading_km
    end

    def view_template
      turbo_frame_tag 'odometer_reading' do
        div(class: 'p-6 space-y-4') do
          case state
          when :initial
            photo_button
            or_type_separator
          when :read
            read_badge
          when :unreadable
            unreadable_card
          end

          reading_block

          form_with(model: @vehicle, url: helpers.vehicle_path, method: :patch, class: 'flex flex-col gap-4', data: { turbo_frame: 'modal' }) do |form|
            div(class: 'flex flex-col gap-4', data: { controller: 'odometer-preview', odometer_preview_current_km_value: @vehicle.odometer_km }) do
              field_input(form)
              cards_section
            end
            retry_label if state == :read
            action_buttons
          end
        end
      end
    end

    private

    def state
      return :initial unless @attempted

      @reading_km ? :read : :unreadable
    end

    def field_value
      state == :read ? @reading_km : @vehicle.odometer_km
    end

    def photo_button
      label(for:   'odometer_photo_input',
            class: 'w-full flex items-center justify-center gap-2 rounded-xl py-3 text-sm font-semibold bg-slate-900 text-white cursor-pointer',
            data:  { odometer_photo_target: 'choice' }) do
        render PhlexIcons::Lucide::Camera.new(class: 'w-[18px] h-[18px]')
        plain t('vehicle.odometer_reading.photo')
      end
    end

    def or_type_separator
      div(class: 'flex items-center gap-3 text-xs text-slate-400', data: { odometer_photo_target: 'choice' }) do
        div(class: 'h-px flex-1 bg-slate-200')
        plain t('vehicle.odometer_reading.or_type')
        div(class: 'h-px flex-1 bg-slate-200')
      end
    end

    def read_badge
      span(class: 'inline-flex items-center gap-1.5 rounded-full px-2.5 py-1 text-[11px] font-semibold text-emerald-700 bg-emerald-50 border border-emerald-200',
           data:  { odometer_photo_target: 'choice' }) do
        render PhlexIcons::Lucide::Check.new(class: 'w-3 h-3')
        plain t('vehicle.odometer_reading.read_badge')
      end
    end

    def retry_label
      label(for:   'odometer_photo_input',
            class: 'w-full flex items-center justify-center gap-2 rounded-xl py-3 text-sm font-semibold bg-white text-slate-700 border border-slate-200 cursor-pointer',
            data:  { odometer_photo_target: 'choice' }) { plain t('vehicle.odometer_reading.retry') }
    end

    def unreadable_card
      div(class: 'rounded-xl bg-red-50 border border-red-200 p-3', data: { odometer_photo_target: 'choice' }) do
        p(class: 'text-sm font-semibold text-red-800') { t('vehicle.odometer_reading.unreadable_title') }
        p(class: 'text-xs text-red-700 mt-0.5') { t('vehicle.odometer_reading.unreadable_tip') }
        div(class: 'flex gap-2 mt-3') do
          label(for:   'odometer_photo_input',
                class: 'flex-1 flex items-center justify-center min-h-11 rounded-lg bg-white border border-red-200 py-2 text-sm font-semibold text-red-700 cursor-pointer') do
            t('vehicle.odometer_reading.retry')
          end
          button(type: 'button', class: 'flex-1 min-h-11 rounded-lg bg-white border border-slate-200 py-2 text-sm font-semibold text-slate-700',
                 data: { action: 'odometer-photo#focusField' }) { t('vehicle.odometer_reading.type_km') }
        end
      end
    end

    def reading_block
      div(class: 'hidden flex items-center gap-3 rounded-xl bg-slate-50 border border-slate-200 p-3',
          data:  { odometer_photo_target: 'reading' }) do
        img(class: 'w-14 h-14 rounded-lg object-cover', alt: '', data: { odometer_photo_target: 'thumb' })
        div(class: 'flex items-center gap-2') do
          div(class: 'w-4 h-4 rounded-full border-2 border-slate-300 border-t-blue-600 animate-spin')
          span(class: 'text-sm font-medium text-slate-700') { t('vehicle.odometer_reading.reading') }
        end
      end
    end

    def field_input(form)
      div do
        label(class: 'block text-sm font-medium text-blue-900 mb-1') { t('vehicle.odometer_reading.label') }
        div(class: 'relative', data: { controller: 'integer-field' }) do
          input(type: 'text', inputmode: 'numeric', autocomplete: 'off',
                value: helpers.number_with_delimiter(field_value, delimiter: '.'),
                class: 'w-full rounded-lg border border-blue-200 px-3 py-3 pr-12 text-2xl font-bold tabular-nums ' \
                       'focus:outline-none focus:ring-2 focus:ring-blue-500',
                data: { integer_field_target: 'display', odometer_photo_target: 'field', action: 'input->integer-field#format' })
          render form.hidden_field(:odometer_km, value: field_value, data: { integer_field_target: 'input' })
          span(class: 'absolute right-3 top-1/2 -translate-y-1/2 text-slate-400 font-medium') { t('vehicle.odometer.unit') }
        end
        p(class: 'text-xs text-slate-500 mt-1 tabular-nums') do
          t('vehicle.odometer_reading.before', km: helpers.number_with_delimiter(@vehicle.odometer_km, delimiter: '.'))
        end
      end
    end

    def cards_section
      div(class: 'hidden rounded-xl bg-blue-50 border border-blue-200 p-3', data: { odometer_preview_target: 'advance' }) do
        p(class: 'text-sm font-semibold text-blue-900') { t('vehicle.odometer_reading.advance_title') }
        p(class: 'text-xs text-blue-800 mt-0.5 tabular-nums', data: { odometer_preview_target: 'advanceLine' })
      end

      div(class: 'hidden rounded-xl bg-amber-50 border border-amber-200 p-3 flex gap-2.5', data: { odometer_preview_target: 'warn' }) do
        render PhlexIcons::Lucide::TriangleAlert.new(class: 'w-4 h-4 text-amber-600 flex-shrink-0 mt-0.5')
        p(class: 'text-xs text-amber-800 leading-snug') do
          t('vehicle.odometer_reading.below_current', km: helpers.number_with_delimiter(@vehicle.odometer_km, delimiter: '.'))
        end
      end
    end

    def action_buttons
      div(class: 'flex gap-3 pt-2') do
        button(type: 'button', data: { action: 'modal#close' }, class: button_classes(variant: :secondary, full_width: true)) do
          t('vehicle.odometer_reading.cancel')
        end
        button(type: 'submit', class: "#{button_classes(variant: :primary, full_width: true)} disabled:opacity-40",
               data: { odometer_photo_target: 'confirm' }) { t('vehicle.odometer_reading.confirm') }
      end
    end
  end
end
