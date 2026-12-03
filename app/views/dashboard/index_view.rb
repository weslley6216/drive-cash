module Dashboard
  class IndexView < ApplicationComponent
    include CardStyles
    include TopbarStyles

    def initialize(totals:, user:, unread_count:, filters: {}, recent_activity: [], categories: [], today: nil,
                   monthly_goal: nil)
      @totals = totals
      @user = user
      @unread_count = unread_count
      @filters = filters
      @recent_activity = recent_activity
      @categories = categories
      @today = today
      @monthly_goal = monthly_goal
    end

    def view_template
      render LayoutComponent.new(title: t('.title'), bottom_nav: :home, sidebar_nav: :home, turbo_cache: false) do
        render ScreenComponent.new(frame: true) do |screen|
          screen.with_header { topbar_section }
          screen.with_content do
            div(class: 'lg:hidden pt-[5px] mb-4') { period_filter(:chips) } unless first_use?
            content_section
            render FabComponent.new(filters: { year: @filters[:year], month: @filters[:month] }, bottom_nav: true)
          end
        end
        turbo_frame_tag 'modal'
      end
    end

    private

    def topbar_section
      phone_header
      render DesktopTopbarComponent.new(
        title:        t('.greeting', name: @user.first_name),
        subtitle:     t('.subtitle_period', year: @filters[:year]),
        unread_count: @unread_count
      ) do |topbar|
        topbar.with_actions do
          period_filter(:compact) unless first_use?
          new_record_link
        end
      end
    end

    def phone_header
      div(class: "#{first_use? ? PHONE_BAR : PHONE_BAR_ABOVE_CHIPS} lg:hidden") do
        div(class: 'flex items-center justify-between') do
          div do
            p(class: 'text-xs font-medium text-slate-500 uppercase tracking-wider') { t('.eyebrow') }
            h1(class: 'text-2xl font-bold text-slate-800 mt-0.5') { t('.greeting', name: @user.first_name) }
          end
          div(class: 'flex items-center gap-2') do
            bell_button
            avatar_link
          end
        end
      end
    end

    def new_record_link
      link_to(new_record_path,
              data:  { turbo_frame: '_top' },
              class: 'flex items-center gap-2 bg-blue-600 hover:bg-blue-700 text-white rounded-lg px-4 py-2 text-sm font-semibold') do
        render PhlexIcons::Lucide::Plus.new(class: 'w-4 h-4', 'stroke-width': '2.4')
        plain t('.new_record')
      end
    end

    def period_filter(variant)
      render FilterComponent.new(
        selected_year:   @filters[:year],
        selected_month:  @filters[:month],
        available_years: @filters[:available_years],
        variant:         variant
      )
    end

    def first_use?
      empty? && @filters[:available_years].to_a.size <= 1
    end

    def bell_button
      render NotificationBellComponent.new(unread_count: @unread_count)
    end

    def avatar_link
      a(href: account_path, aria_label: t('.account'), data: { turbo_frame: '_top' }, class: 'rounded-full') do
        render AvatarComponent.new(user: @user, size_classes: 'w-9 h-9 text-sm font-semibold')
      end
    end

    def content_section
      if empty?
        empty_region
      else
        render Notifications::PushInviteComponent.new
        primary_grid
        stats_grid_section
        monthly_goal_mobile_section
        secondary_grid
      end
    end

    def empty?
      @totals[:earnings].to_f.zero? && @totals[:expenses].to_f.zero?
    end

    def empty_region
      div(class: 'space-y-4') do
        render Dashboard::EmptyHeroComponent.new(year: @filters[:year])
        div(class: CARD) do
          render EmptyStateComponent.new(
            icon:            PhlexIcons::Lucide::Receipt,
            icon_color:      'text-blue-600',
            ring:            'bg-blue-50 border-blue-100',
            title:           t('empty_states.home.title'),
            description:     t('empty_states.home.description'),
            cta_label:       t('empty_states.home.cta'),
            cta_path:        new_record_path(type: 'earning'),
            cta_icon:        PhlexIcons::Lucide::Plus,
            secondary_label: t('empty_states.home.secondary'),
            secondary_path:  helpers.chat_root_path
          )
        end
      end
    end

    def primary_grid
      div(class: 'grid grid-cols-1 lg:grid-cols-12 gap-4 lg:gap-5 mb-4 lg:mb-6') do
        div(id: 'hero_profit_card', class: 'lg:col-span-8') do
          render HeroProfitCardComponent.new(hero: hero_payload)
        end

        div(class: 'lg:col-span-4 flex flex-col gap-4 lg:gap-5') do
          render CajuQuickAccessComponent.new
          div(id: 'today_card') { render TodayCardComponent.new(**@today) if @today }
        end
      end
    end

    def hero_payload
      monthly_view = @filters[:month].present?
      HeroProfitCardComponent::Payload.new(
        profit:         @totals[:profit],
        change_percent: @totals[:change_percent],
        profit_per_day: @totals[:profit_per_day],
        days_count:     @totals[:days],
        series:         monthly_view ? @totals[:daily_profit_series] : @totals[:monthly_profit_series],
        year:           @filters[:year],
        month:          @filters[:month]
      )
    end

    def monthly_goal_mobile_section
      div(id: 'monthly_goal_card', class: 'lg:hidden mb-4') do
        render Goals::MonthlyGoalCardComponent.new(progress: @monthly_goal) if @monthly_goal
      end
    end

    def stats_grid_section
      render StatsGridComponent.new(
        totals: @totals,
        month:  @filters[:month],
        year:   @filters[:year]
      )
    end

    def secondary_grid
      div(class: 'grid grid-cols-1 lg:grid-cols-12 gap-4 lg:gap-5 mb-6') do
        div(id: 'recent_activity', class: 'lg:col-span-7') do
          render RecentActivityComponent.new(rows: @recent_activity)
        end
        div(id: 'category_breakdown', class: 'lg:col-span-5') do
          render CategoryBreakdownComponent.new(categories: @categories)
        end
      end
    end
  end
end
