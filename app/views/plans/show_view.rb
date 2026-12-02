module Plans
  class ShowView < ApplicationView
    include TopbarStyles

    def initialize(comparison:, caju_usage:, unread_count:)
      @comparison = comparison
      @caju_usage = caju_usage
      @unread_count = unread_count
    end

    def view_template
      render LayoutComponent.new(title: t('.title'), bottom_nav: :more, sidebar_nav: :more) do
        div(class: 'contents', data: { controller:                'plan-billing',
                                       plan_billing_active_class: PriceToggleComponent::ACTIVE_CLASSES,
                                       plan_billing_idle_class:   PriceToggleComponent::IDLE_CLASSES }) do
          render ScreenComponent.new do |screen|
            screen.with_header do
              mobile_header
              desktop_topbar
            end
            screen.with_content do
              mobile_layout
              desktop_layout
            end
          end
        end
      end
    end

    private

    def mobile_layout
      div(class: 'lg:hidden pb-10 pt-1 space-y-5') do
        current_plan_card
        div(class: 'text-center') { render PriceToggleComponent.new(discount_percent: @comparison.yearly_discount_percent) }
        render ProCardComponent.new(comparison: @comparison)
        render FreeCardComponent.new(comparison: @comparison)
      end
    end

    def mobile_header
      div(class: "#{PHONE_BAR} flex items-start gap-2 lg:hidden") do
        link_to(helpers.account_path, class: 'p-1 -ml-1 mt-0.5 text-slate-500') do
          render PhlexIcons::Lucide::ArrowLeft.new(class: 'w-[22px] h-[22px]')
        end
        div do
          h1(class: 'text-xl font-bold text-slate-900') { t('.heading') }
          p(class: 'text-xs text-slate-500') { t('.mobile_subtitle') }
        end
      end
    end

    def current_plan_card
      div(class: 'bg-white rounded-2xl border border-slate-100 shadow-sm p-4') do
        div(class: 'flex items-center gap-3') do
          div(class: 'w-10 h-10 rounded-xl bg-slate-100 text-slate-600 flex items-center justify-center flex-shrink-0') do
            render PhlexIcons::Lucide::Wallet.new(class: 'w-[18px] h-[18px]')
          end
          div(class: 'flex-1 min-w-0') do
            p(class: 'text-sm font-bold text-slate-800') { t('.current_plan') }
            p(class: 'text-xs text-slate-500') { t('.caju_usage', used: @caju_usage.used, limit: @caju_usage.limit) }
          end
        end
        div(class: 'mt-3 h-1.5 bg-slate-100 rounded-full overflow-hidden') do
          div(class: 'h-full bg-amber-500 rounded-full', style: "width: #{caju_percent}%")
        end
      end
    end

    def caju_percent
      [@caju_usage.used * 100 / @caju_usage.limit, 100].min
    end

    def desktop_layout
      div(class: 'hidden lg:block') do
        div(class: 'max-w-3xl mx-auto') do
          desktop_pitch
          div(class: 'grid grid-cols-2 gap-6 items-start') do
            render FreeCardComponent.new(comparison: @comparison)
            render ProCardComponent.new(comparison: @comparison)
          end
        end
      end
    end

    def desktop_topbar
      render DesktopTopbarComponent.new(title: t('.heading'), subtitle: t('.desktop_subtitle'), unread_count: @unread_count) do |topbar|
        topbar.with_actions { render PriceToggleComponent.new(discount_percent: @comparison.yearly_discount_percent) }
      end
    end

    def desktop_pitch
      div(class: 'text-center mb-8 mt-2') do
        h2(class: 'text-3xl font-bold text-slate-900 tracking-tight') { t('.desktop_headline') }
        p(class: 'text-sm text-slate-500 mt-2') { t('.desktop_subheadline') }
      end
    end
  end
end
