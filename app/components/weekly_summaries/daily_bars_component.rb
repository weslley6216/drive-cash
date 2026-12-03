module WeeklySummaries
  class DailyBarsComponent < ApplicationComponent
    include BarTooltip

    def initialize(week:, days:, best_day_index:, empty_days: [], negative_days: [], blank_week: false)
      @week = week
      @days = days
      @best_day_index = best_day_index
      @empty_days = empty_days
      @negative_days = negative_days
      @blank_week = blank_week
    end

    def view_template
      div(class: 'bg-white rounded-xl shadow-sm border border-slate-100 p-4') do
        h3(class: 'text-sm font-semibold text-slate-800 mb-3') { t('weekly_summaries.show.daily_title') }
        bars
        day_sentence
      end
    end

    private

    def bars
      div(class: 'relative [--pos:75px] lg:[--pos:129px]', style: neg_style,
          data: { controller: 'bar-tooltip', bar_tooltip_placement_value: 'above-or-side',
                 bar_tooltip_dismiss_outside_value: 'true', bar_tooltip_dim_opacity_value: '0.4',
                 bar_tooltip_negative_class: 'text-red-400', bar_tooltip_positive_class: 'text-white' }) do
        tooltip_node
        baseline if @negative_days.any?
        div(class: 'flex items-end justify-between gap-2 h-[calc(var(--pos)+var(--neg)+21px)]') do
          @days.each_with_index { |day, index| bar(day, index) }
        end
      end
    end

    def baseline
      div(class: 'absolute left-0 right-0 border-t border-slate-300 pointer-events-none z-10', style: 'top: var(--pos)')
    end

    def bar(day, index)
      day.future ? future_bar(day, index) : past_bar(day, index)
    end

    def past_bar(day, index)
      best = index == @best_day_index

      div(class: 'flex-1 h-full flex flex-col items-center gap-1.5 rounded-md outline-none cursor-pointer',
          role: 'button', tabindex: '0', aria_label: aria_label(day), data: column_data(day, index)) do
        bar_fill(day, best)
        span(class: "text-[10px] #{past_label_class(day, best)}") do
          plain I18n.t('date.abbr_day_names')[day.date.wday]
        end
      end
    end

    def future_bar(day, index)
      div(class: 'flex-1 h-full flex flex-col items-center gap-1.5 rounded-md outline-none',
          aria_hidden: 'true', data: { weekday: index }) do
        bar_fill(day, false)
        span(class: "text-[10px] #{index == @best_day_index ? 'font-bold text-blue-600' : 'text-slate-300'}") do
          plain I18n.t('date.abbr_day_names')[day.date.wday]
        end
      end
    end

    def past_label_class(day, best)
      return 'font-bold text-blue-600' if best
      return 'font-semibold text-red-600' if negative_day?(day)

      'text-slate-400'
    end

    def bar_fill(day, best)
      div(class: 'w-full flex-1 flex flex-col') do
        positive_area(day, best)
        negative_area(day)
      end
    end

    def positive_area(day, best)
      div(class: 'w-full flex-1 flex items-end') do
        positive_fill(day, best) unless negative_day?(day)
      end
    end

    def positive_fill(day, best)
      div(class: "w-full rounded-md #{bar_color(day.profit, best)}", style: "height: #{bar_height(day.profit)}",
          data: { bar_tooltip_target: 'fill' })
    end

    def negative_area(day)
      div(class: 'w-full h-[var(--neg)]') do
        negative_fill(day) if negative_day?(day)
      end
    end

    def negative_fill(day)
      div(class: 'w-full rounded-md bg-red-300', style: negative_bar_style(day),
          data: { bar_tooltip_target: 'fill', active_classes: 'bg-red-500', inactive_classes: 'bg-red-300' })
    end

    def negative_day?(day)
      @negative_days.include?(day)
    end

    def column_data(day, index)
      {
        weekday:            index,
        bar_tooltip_target: 'column',
        index:              index,
        label_text:         label_text(day.date),
        muted:              day.empty.to_s,
        negative:           day.profit.negative?.to_s,
        net:                format_currency(day.profit),
        earnings:           format_currency(day.earnings),
        expenses:           format_currency(day.expenses),
        trips:              day.trips,
        action:             COLUMN_ACTIONS
      }
    end

    def label_text(date)
      t('weekly_summaries.show.tooltip.day_label', weekday: I18n.t('date.abbr_day_names')[date.wday],
                                                    day: date.strftime('%d'), month: I18n.t('date.abbr_month_names')[date.month])
    end

    def aria_label(day)
      return "#{upcase_first(label_text(day.date))}: #{t('weekly_summaries.show.tooltip.no_data')}" if day.empty

      t('weekly_summaries.show.tooltip.aria', label: upcase_first(label_text(day.date)), net: format_currency(day.profit),
                                              earnings: format_currency(day.earnings), expenses: format_currency(day.expenses),
                                              trips: t('weekly_summaries.show.tooltip.aria_trips', count: day.trips))
    end

    def tooltip_node
      div(class: 'absolute z-20 pointer-events-none hidden', data: { bar_tooltip_target: 'tooltip' }) do
        div(class: 'relative bg-slate-900 text-white rounded-lg px-3 py-2 shadow-xl whitespace-nowrap') do
          p(class: 'text-[10px] font-semibold text-slate-400 mb-1 uppercase tracking-wide', data: { bar_tooltip_target: 'label' })
          p(class: 'text-xs text-slate-400 hidden', data: { bar_tooltip_target: 'noData' }) { plain t('weekly_summaries.show.tooltip.no_data') }
          div(class: 'min-w-[126px]', data: { bar_tooltip_target: 'values' }) do
            p(class: 'text-base font-bold tabular-nums text-white', data: { bar_tooltip_target: 'field', field: 'net', signed: 'true' })
            p(class: 'text-[10px] text-slate-400 mb-1.5') { plain t('weekly_summaries.show.tooltip.net_caption') }
            div(class: 'space-y-1 pt-1.5 border-t border-white/10') do
              tooltip_dot_row('bg-emerald-400', t('weekly_summaries.show.tooltip.earnings'), 'earnings')
              tooltip_dot_row('bg-red-400', t('weekly_summaries.show.tooltip.expenses'), 'expenses')
              tooltip_icon_row(t('weekly_summaries.show.trips'), 'trips')
            end
          end
          div(class: 'absolute w-2 h-2 bg-slate-900', data: { bar_tooltip_target: 'arrow' })
        end
      end
    end

    def tooltip_dot_row(dot_class, label, field)
      div(class: 'flex items-center gap-2 text-xs') do
        span(class: 'w-3 flex justify-center') { span(class: "w-1.5 h-1.5 rounded-full #{dot_class}") }
        tooltip_row_tail(label, field)
      end
    end

    def tooltip_icon_row(label, field)
      div(class: 'flex items-center gap-2 text-xs') do
        render PhlexIcons::Lucide::Route.new(class: 'w-3 h-3 text-slate-400')
        tooltip_row_tail(label, field)
      end
    end

    def tooltip_row_tail(label, field)
      span(class: 'text-slate-300') { plain label }
      span(class: 'font-semibold tabular-nums ml-auto pl-3', data: { bar_tooltip_target: 'field', field: field })
    end

    def bar_color(value, best)
      return 'bg-slate-100' unless value.positive?

      best ? 'bg-blue-600' : 'bg-blue-200'
    end

    def bar_height(value)
      return '4px' unless value.positive?

      "#{(value.to_f / scale_reference * 100).round(1)}%"
    end

    def best_value
      @days[@best_day_index].profit
    end

    def negative_bar_style(day)
      "height: max(4px, calc(var(--pos) * #{negative_ratio(day.profit)}))"
    end

    def negative_ratio(profit)
      (profit.abs.to_f / scale_reference).round(3)
    end

    def neg_style
      return '--neg: 0px' if @negative_days.empty?

      "--neg: max(8px, calc(var(--pos) * #{negative_ratio(worst_negative_magnitude)}))"
    end

    def scale_reference
      [best_profit, worst_negative_magnitude].max
    end

    def best_profit
      @best_day_index ? best_value : 0
    end

    def worst_negative_magnitude
      @negative_days.map { |day| day.profit.abs }.max || 0
    end

    def day_sentence
      return blank_week_sentence if @blank_week
      return if @best_day_index.nil? && @empty_days.empty? && @negative_days.empty?

      p(class: 'text-xs text-slate-500 mt-3') do
        best_day_sentence
        negative_days_sentence
        empty_days_sentence
      end
    end

    def blank_week_sentence
      p(class: 'text-xs text-slate-500 mt-3') { plain t('weekly_summaries.show.blank_week') }
    end

    def best_day_sentence
      return if @best_day_index.nil?

      weekday_name = I18n.t('weekly_summaries.show.weekdays')[dates[@best_day_index].wday]

      plain "#{t('weekly_summaries.show.best_day', day: weekday_name)} "
      strong(class: 'text-slate-700') { format_currency(best_value) }
      plain '. '
    end

    def empty_days_sentence
      return if @empty_days.empty?

      names = @empty_days.map { |date| I18n.t('weekly_summaries.show.weekdays')[date.wday].downcase }.to_sentence

      plain t('weekly_summaries.show.empty_days', days: upcase_first(names))
    end

    def negative_days_sentence
      return if @negative_days.empty?

      names = @negative_days.map { |day| I18n.t('weekly_summaries.show.weekdays')[day.date.wday].downcase }.to_sentence

      plain "#{t('weekly_summaries.show.negative_days', count: @negative_days.size, days: upcase_first(names))} "
      negative_values
      plain '. '
    end

    def negative_values
      @negative_days.each_with_index do |day, index|
        plain negative_connector(index) if index.positive?
        strong(class: 'text-red-700') { "−#{format_currency(day.profit.abs)}" }
      end
    end

    def negative_connector(index)
      return I18n.t('support.array.two_words_connector') if @negative_days.size == 2

      index == @negative_days.size - 1 ? I18n.t('support.array.last_word_connector') : I18n.t('support.array.words_connector')
    end

    def upcase_first(text)
      "#{text[0].upcase}#{text[1..]}"
    end

    def dates
      @dates ||= @days.map(&:date)
    end
  end
end
