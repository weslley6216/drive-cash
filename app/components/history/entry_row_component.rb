module History
  class EntryRowComponent < ApplicationComponent
    def initialize(record:, context:)
      @record = record
      @context = context
      @row = EntryRows.for(record)
    end

    def view_template
      link_to(
        public_send(@row.detail_route, @record, context: @context),
        data:  { turbo_frame: 'modal' },
        class: 'flex items-center gap-3 px-4 py-3 hover:bg-slate-50 active:bg-slate-50 transition-colors',
        aria:  { label: @row.detail_label },
        title: @row.detail_label
      ) do
        render History::EntryIconComponent.new(row: @row)
        body_block
        amount_block
      end
    end

    private

    def body_block
      div(class: 'flex-1 min-w-0') do
        div(class: 'flex items-center gap-2 min-w-0') do
          p(class: 'text-sm font-semibold text-slate-800 truncate') { @row.label_text }
          pending_badge if @row.unpaid?
        end
        p(class: 'text-xs text-slate-500 truncate') { @row.description_text }
      end
    end

    def amount_block
      span(class: class_names('text-sm font-bold whitespace-nowrap', @row.amount_color)) do
        "#{@row.sign}#{format_currency(@record.amount)}"
      end
    end

    def pending_badge
      span(class: 'text-[9px] font-bold uppercase text-amber-700 bg-amber-100 border border-amber-200 rounded-full px-1.5 py-0.5 shrink-0') do
        t('history.index.day_group.unpaid_badge')
      end
    end
  end
end
