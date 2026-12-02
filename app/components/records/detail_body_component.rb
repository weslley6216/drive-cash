module Records
  class DetailBodyComponent < ApplicationComponent
    STATUS_TONES = {
      paid:     'text-emerald-700 bg-emerald-50 border-emerald-200',
      received: 'text-emerald-700 bg-emerald-50 border-emerald-200',
      pending:  'text-amber-700 bg-amber-100 border-amber-200'
    }.freeze

    def initialize(detail:)
      @detail = detail
    end

    def view_template
      summary
      fields
      p(class: 'text-xs text-slate-400 text-center mt-3') { @detail.created_text }
    end

    private

    def summary
      div(class: 'flex flex-col items-center text-center gap-2') do
        render History::EntryIconComponent.new(row: @detail, size: :detail)
        p(class: "text-3xl font-bold tracking-tight tabular-nums #{@detail.amount_color}") do
          "#{@detail.sign}#{format_currency(@detail.amount)}"
        end
        div(class: 'flex items-center gap-2') do
          span(class: 'text-sm font-medium text-slate-600') { @detail.label_text }
          status_pill
        end
      end
    end

    def status_pill
      span(class: "text-[10px] font-bold uppercase tracking-wide rounded-full px-2 py-0.5 border #{STATUS_TONES.fetch(@detail.status_key)}") do
        t("records.show_view.status.#{@detail.status_key}")
      end
    end

    def fields
      dl(class: 'mt-5 rounded-xl border border-slate-200 bg-white px-4 divide-y divide-slate-100') do
        @detail.fields.each do |field|
          div(class: 'flex items-baseline justify-between gap-4 py-3') do
            dt(class: 'text-sm text-slate-500 flex-shrink-0') { field[:label] }
            dd(class: 'text-sm font-medium text-slate-800 text-right min-w-0') { field[:value] }
          end
        end
      end
    end
  end
end
