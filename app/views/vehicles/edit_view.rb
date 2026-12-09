module Vehicles
  class EditView < ApplicationView
    READING_TIMEOUT_MS = 20_000

    def initialize(vehicle:)
      @vehicle = vehicle
      @theme = :blue
    end

    def view_template
      turbo_frame_tag 'modal' do
        div(class: modal_backdrop_classes, data: { controller: 'modal', action: 'mousedown->modal#handleBackgroundClick' }) do
          div(class: "#{modal_content_classes} #{modal_theme_classes(theme: @theme)}") do
            render_header
            render_body
          end
        end
      end
    end

    private

    def render_header
      div(class: modal_header_classes) do
        h2(class: "#{modal_title_classes} #{title_classes(theme: @theme)}") { t('vehicle.odometer_reading.title') }
        button(type: 'button', data: { action: 'modal#close' }, class: modal_close_button_classes) { '×' }
      end
    end

    def render_body
      div(data: { controller: 'odometer-photo', odometer_photo_timeout_value: READING_TIMEOUT_MS,
                  odometer_photo_events_url_value: helpers.vehicle_odometer_reading_events_path,
                  action: 'turbo:frame-render->odometer-photo#rendered visibilitychange@document->odometer-photo#visibility' }) do
        input(type: 'file', id: 'odometer_photo_input', class: 'hidden', accept: 'image/*', capture: 'environment',
              data: { odometer_photo_target: 'file', action: 'change->odometer-photo#read' })
        form_with(url: helpers.vehicle_odometer_reading_path, method: :post, multipart: true,
                  data: { turbo_frame: 'odometer_reading', odometer_photo_target: 'form', loading_skip: '',
                          action: 'turbo:submit-start->odometer-photo#watch turbo:submit-end->odometer-photo#settle ' \
                                  'turbo:before-fetch-response->odometer-photo#responded ' \
                                  'turbo:fetch-request-error->odometer-photo#failed' },
                  class: 'hidden') do
          input(type: 'hidden', name: 'photo', data: { odometer_photo_target: 'photo' })
          input(type: 'hidden', name: 'attempt', data: { odometer_photo_target: 'attempt' })
        end
        render Vehicles::OdometerReadingView.new(vehicle: @vehicle)
      end
    end
  end
end
