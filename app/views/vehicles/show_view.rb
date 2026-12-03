module Vehicles
  class ShowView < ApplicationView
    include TopbarStyles
    include CardStyles

    MOBILE_MAINTENANCE_LIMIT = 5

    def initialize(payload:, unread_count:, vehicle_form: nil, modal_src: nil)
      @payload = payload
      @unread_count = unread_count
      @vehicle_form = vehicle_form
      @modal_src = modal_src
    end

    def view_template
      render LayoutComponent.new(title: t('vehicle.title'), bottom_nav: :more, sidebar_nav: :vehicle) do
        render ScreenComponent.new do |screen|
          unless @vehicle_form
            screen.with_header do
              header_mobile
              desktop_topbar
            end
          end
          screen.with_content do
            if @vehicle_form
              empty_state
            else
              dashboard_layout
            end
          end
        end
        turbo_frame_tag 'modal', src: @modal_src
      end
    end

    private

    def empty_state
      div(class: 'py-12 space-y-6') do
        render Vehicles::EmptyVehicleComponent.new
        div(id: 'vehicle-registration') do
          render Vehicles::RegistrationFormComponent.new(vehicle: @vehicle_form)
        end
      end
    end

    def dashboard_layout
      div(class: 'lg:hidden') { mobile_layout }
      div(class: 'hidden lg:block') { desktop_layout }
    end

    def odometer
      @payload[:odometer]
    end

    def tank
      @payload[:tank]
    end

    def maintenances
      @payload[:maintenances]
    end

    def vehicle_subtitle
      vehicle = @payload[:vehicle]
      return '' unless vehicle

      t('vehicle.subtitle', brand: vehicle.brand, vehicle_model: vehicle.vehicle_model, year: vehicle.year)
    end

    def desktop_subtitle
      vehicle = @payload[:vehicle]
      return '' unless vehicle
      return vehicle_subtitle if vehicle.license_plate.blank?

      t('vehicle.desktop_subtitle', brand: vehicle.brand, vehicle_model: vehicle.vehicle_model, year: vehicle.year, plate: vehicle.license_plate)
    end

    def mobile_layout
      div(class: 'space-y-4') do
        render Vehicles::OdometerHeroComponent.new(current_km: odometer[:current_km], km_this_month: odometer[:km_this_month], updated_days_ago: odometer[:updated_days_ago], stale: odometer[:stale])
        div(id: 'vehicle_tank_section') { highlightable_tank(variant: :mobile) }
        div(id: 'vehicle_maintenances_section') { maintenances_section(limit: MOBILE_MAINTENANCE_LIMIT) }
        moves_section
        insight_section(variant: :mobile)
      end
    end

    def header_mobile
      div(class: "#{PHONE_BAR} flex items-start justify-between gap-3 lg:hidden") do
        div(class: 'flex items-start gap-2 min-w-0 flex-1') do
          render BackLinkComponent.new(fallback: helpers.account_path, label: t('vehicle.back'))
          div(class: 'min-w-0') do
            h1(class: 'text-2xl font-bold text-slate-800 leading-tight truncate') { t('vehicle.title') }
            p(class: 'text-sm text-slate-500 mt-0.5') { vehicle_subtitle }
          end
        end
        link_to(helpers.edit_vehicle_path,
                class: 'w-9 h-9 rounded-full bg-white border border-slate-200 shadow-sm flex items-center justify-center text-slate-600',
                data:  { turbo_frame: 'modal' }) do
          render PhlexIcons::Lucide::Pencil.new(class: 'w-[18px] h-[18px]')
        end
      end
    end

    def render_tank_card(variant:)
      render Vehicles::TankBalanceCardComponent.new(balance: tank[:balance], full: tank[:full], last_fill: tank[:last_fill], consumed: tank[:consumed], variant: variant)
    end

    def highlightable_tank(variant:)
      div(data: { controller: 'highlight', highlight_active_class: HIGHLIGHT_RING }) do
        div(id: 'vehicle_tank', class: 'rounded-2xl') { render_tank_card(variant: variant) }
      end
    end

    def maintenances_section(limit:)
      div do
        div(class: 'flex items-center justify-between mb-2 px-1') do
          h3(class: 'text-sm font-semibold text-slate-700') { t('vehicle.maintenances.title') }
          span(class: 'text-xs text-slate-400') { t('vehicle.maintenances.by_km') }
        end
        maintenances_list(limit: limit)
      end
    end

    def maintenances_list(limit:, catalog: true, variant: :mobile)
      shown = limit ? maintenances.first(limit) : maintenances
      div(class: maintenances_list_classes(variant), data: { controller: 'highlight', highlight_active_class: HIGHLIGHT_RING }) do
        if maintenances.empty?
          empty_row(t('vehicle.maintenances.empty'))
        else
          shown.each { |entry| render Vehicles::MaintenanceRowComponent.new(row: entry, variant: variant) }
        end
        catalog_button(hidden: maintenances.size - shown.size) if catalog
      end
    end

    def maintenances_list_classes(variant)
      return 'space-y-2.5' if variant != :desktop || maintenances.empty?

      'bg-white rounded-xl border border-slate-200 divide-y divide-slate-100'
    end

    def desktop_maintenances_section
      div do
        desktop_section_header(t('vehicle.maintenances.title'), t('vehicle.maintenances.by_km_desktop')) do
          link_to(helpers.new_maintenance_path,
                  class: 'text-sm font-medium text-blue-600 hover:underline flex items-center gap-1',
                  data:  { turbo_frame: 'modal' }) do
            render PhlexIcons::Lucide::CirclePlus.new(class: 'w-[15px] h-[15px]')
            plain t('vehicle.maintenances.add')
          end
        end
        maintenances_list(limit: nil, catalog: false, variant: :desktop)
      end
    end

    def desktop_moves_section
      div do
        desktop_section_header(t('vehicle.moves.title'), t('vehicle.moves.subtitle_desktop')) do
          link_to(t('vehicle.moves.view_all'), helpers.refuelings_path, class: 'text-sm font-medium text-blue-600 hover:underline')
        end
        moves_card(variant: :desktop)
        p(class: 'text-[11px] text-slate-400 mt-2') { t('vehicle.moves.auto_debit_desktop') }
      end
    end

    def desktop_section_header(title, subtitle)
      div(class: 'flex items-center justify-between mb-3') do
        div do
          h2(class: 'text-base font-semibold text-slate-800') { title }
          p(class: 'text-xs text-slate-500') { subtitle }
        end
        yield
      end
    end

    def catalog_button(hidden:)
      link_to(helpers.new_maintenance_path,
              class: 'w-full flex items-center justify-center gap-2 rounded-xl border border-dashed border-slate-300 bg-white/60 py-3 text-sm font-medium text-slate-600 hover:bg-white',
              data:  { turbo_frame: 'modal' }) do
        render PhlexIcons::Lucide::CirclePlus.new(class: 'w-[17px] h-[17px]')
        plain t('vehicle.maintenances.add')
        if hidden.positive?
          span(class: 'text-slate-400') { " #{t('vehicle.maintenances.hidden_ok', count: hidden)}" }
        end
      end
    end

    def moves_section
      div do
        div(class: 'flex items-center justify-between mb-2 px-1') do
          h3(class: 'text-sm font-semibold text-slate-700') { t('vehicle.moves.title') }
          link_to(t('vehicle.moves.view_all'), helpers.refuelings_path, class: 'text-xs font-medium text-blue-600')
        end
        moves_card
        p(class: 'text-[11px] text-slate-400 mt-1.5 px-1') { t('vehicle.moves.auto_debit') }
      end
    end

    def moves_card(variant: :mobile)
      moves = tank[:moves]
      if moves.empty?
        empty_row(t('vehicle.moves.title'))
      else
        div(class: moves_card_classes(variant)) do
          moves.each_with_index do |move, index|
            render Vehicles::TankMoveRowComponent.new(move: move, border: index < moves.size - 1, variant: variant)
          end
        end
      end
    end

    def moves_card_classes(variant)
      return 'bg-white rounded-xl border border-slate-200 divide-y divide-slate-100' if variant == :desktop

      'bg-white rounded-2xl border border-slate-100 overflow-hidden'
    end

    def insight_section(variant:)
      insight = @payload[:insights].first
      return unless insight

      render Vehicles::InsightCardComponent.new(insight: insight, variant: variant)
    end

    def desktop_layout
      div(class: 'space-y-6') do
        desktop_row_one
        desktop_row_two
        insight_section(variant: :desktop)
      end
    end

    def desktop_topbar
      render DesktopTopbarComponent.new(title: t('vehicle.title'), subtitle: desktop_subtitle, unread_count: @unread_count) do |topbar|
        topbar.with_actions do
          edit_button
          update_km_button
        end
      end
    end

    def edit_button
      link_to(helpers.edit_vehicle_path,
              class: 'flex items-center gap-2 bg-white border border-slate-200 rounded-lg px-3 py-2 text-sm font-medium text-slate-700 hover:bg-slate-50',
              data:  { turbo_frame: 'modal' }) do
        render PhlexIcons::Lucide::Pencil.new(class: 'w-[15px] h-[15px] text-slate-500')
        plain t('vehicle.edit')
      end
    end

    def update_km_button
      tone = odometer[:stale] ? 'bg-amber-500 hover:bg-amber-600' : 'bg-blue-600 hover:bg-blue-700'
      link_to(helpers.edit_vehicle_path,
              class: "rounded-lg px-4 py-2 text-sm font-semibold flex items-center gap-2 text-white #{tone}",
              data:  { turbo_frame: 'modal' }) do
        render PhlexIcons::Lucide::Camera.new(class: 'w-4 h-4')
        plain t('vehicle.odometer.update')
      end
    end

    def desktop_row_one
      div(class: 'grid grid-cols-12 gap-5') do
        div(class: 'col-span-12 lg:col-span-5') do
          render Vehicles::OdometerHeroComponent.new(current_km: odometer[:current_km], km_this_month: odometer[:km_this_month], updated_days_ago: odometer[:updated_days_ago], stale: odometer[:stale], variant: :desktop)
        end
        div(class: 'col-span-12 lg:col-span-7') { highlightable_tank(variant: :desktop) }
      end
    end

    def desktop_row_two
      div(class: 'grid grid-cols-12 gap-5') do
        div(class: 'col-span-12 lg:col-span-7') { desktop_maintenances_section }
        div(class: 'col-span-12 lg:col-span-5') { desktop_moves_section }
      end
    end

    def empty_row(message)
      div(class: 'bg-white rounded-2xl border border-slate-100 p-6 text-center text-sm text-slate-500') { message }
    end
  end
end
