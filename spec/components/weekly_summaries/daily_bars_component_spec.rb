require 'rails_helper'

RSpec.describe WeeklySummaries::DailyBarsComponent, type: :component do
  let(:week) { Calendars::Week.containing(Date.new(2026, 7, 6)) }
  let(:today) { Date.new(2026, 7, 20) }
  let(:profits) { [182, 240, 0, 156, 268, 141, 0] }
  let(:best_day_index) { 4 }
  let(:empty_days) { [] }
  let(:negative_days) { [] }
  let(:blank_week) { false }
  let(:days) do
    week.range.zip(profits).map do |date, profit|
      WeeklySummaries::Builder::Day.new(date: date, profit: profit, earnings: profit.zero? ? 0 : profit + 100,
                                        expenses: profit.zero? ? 0 : 100, trips: profit.zero? ? 0 : 5,
                                        empty: profit.zero?, future: date > today)
    end
  end
  let(:html) do
    view_context.render(described_class.new(week: week, days: days, best_day_index: best_day_index,
                                            empty_days: empty_days, negative_days: negative_days, blank_week: blank_week))
  end
  let(:page_html) { Capybara.string(html) }

  it 'labels the bars from monday to sunday' do
    labels = html.scan(/<span class="text-\[10px\][^"]*">([^<]+)<\/span>/).flatten

    expect(labels).to eq(%w[seg ter qua qui sex sáb dom])
  end

  it 'highlights the best day and scales bars as a share of the track' do
    expect(html).to include('bg-blue-600')
    expect(html).to include('height: 100.0%')
    expect(html).to include('bg-blue-200')
    expect(html).to include('height: 89.6%')
    expect(html).to include('bg-slate-100')
    expect(html).to include('height: 4px')
  end

  it 'sizes the track with 75px of positive bars on the phone, 129px on the desktop and no red area' do
    chart = page_html.find('[data-controller="bar-tooltip"]')

    expect(chart['class']).to include('[--pos:75px]', 'lg:[--pos:129px]')
    expect(chart['style']).to eq('--neg: 0px')
    expect(html).to include('h-[calc(var(--pos)+var(--neg)+21px)]')
  end

  it 'leaves out the baseline without a day in the red' do
    expect(page_html).to have_no_css('.border-t.border-slate-300')
  end

  it 'wires the shared bar tooltip with the side placement, the outside dismissal and the 0.4 dimming' do
    chart = page_html.find('[data-controller="bar-tooltip"]')

    expect(chart['class']).to include('relative')
    expect(chart['data-bar-tooltip-placement-value']).to eq('above-or-side')
    expect(chart['data-bar-tooltip-dismiss-outside-value']).to eq('true')
    expect(chart['data-bar-tooltip-dim-opacity-value']).to eq('0.4')
    expect(chart['data-bar-tooltip-negative-class']).to eq('text-red-400')
    expect(chart['data-bar-tooltip-positive-class']).to eq('text-white')
  end

  it 'renders the dark tooltip with the date label, the bold net, the three rows and the hidden no-data line' do
    tooltip = page_html.find('[data-bar-tooltip-target="tooltip"]', visible: :all)

    expect(tooltip['class']).to include('absolute', 'z-20', 'pointer-events-none', 'hidden')
    expect(tooltip).to have_css('.relative.bg-slate-900.text-white.rounded-lg.px-3.py-2.shadow-xl.whitespace-nowrap', visible: :all)
    expect(tooltip).to have_css('p.uppercase.tracking-wide[data-bar-tooltip-target="label"]', visible: :all)
    expect(tooltip).to have_css('p.hidden[data-bar-tooltip-target="noData"]', text: 'Sem lançamentos', visible: :all)
    expect(tooltip).to have_css('[data-bar-tooltip-target="values"][class~="min-w-[126px]"]', visible: :all)
    expect(tooltip).to have_css('p.text-base.font-bold.tabular-nums[data-bar-tooltip-target="field"][data-field="net"][data-signed="true"]', visible: :all)
    expect(tooltip).to have_css('p', text: 'líquido do dia', visible: :all)
    expect(tooltip).to have_css('[data-field="earnings"]', visible: :all)
    expect(tooltip).to have_css('[data-field="expenses"]', visible: :all)
    expect(tooltip).to have_css('[data-field="trips"]', visible: :all)
    expect(tooltip).to have_css('span.bg-emerald-400', visible: :all)
    expect(tooltip).to have_css('span.bg-red-400', visible: :all)
    expect(tooltip).to have_css('svg.text-slate-400', visible: :all)
    expect(tooltip.text(:all)).to include('Receitas', 'Despesas', 'Corridas')
    expect(tooltip).to have_css('.bg-slate-900[data-bar-tooltip-target="arrow"]', visible: :all)
  end

  it 'exposes the formatted day values on each bar for the tooltip' do
    monday = page_html.find('[data-weekday="0"]')

    expect(monday['data-bar-tooltip-target']).to eq('column')
    expect(monday['data-index']).to eq('0')
    expect(monday['data-label-text']).to eq('seg, 06/jul')
    expect(monday['data-muted']).to eq('false')
    expect(monday['data-negative']).to eq('false')
    expect(monday['data-net']).to eq("R$\u00A0182,00")
    expect(monday['data-earnings']).to eq("R$\u00A0282,00")
    expect(monday['data-expenses']).to eq("R$\u00A0100,00")
    expect(monday['data-trips']).to eq('5')
    expect(monday).to have_css('[data-bar-tooltip-target="fill"]')
  end

  it 'makes each past bar a button announcing the day and its values' do
    monday = page_html.find('[data-weekday="0"]')

    expect(monday['role']).to eq('button')
    expect(monday['tabindex']).to eq('0')
    expect(monday['class']).to include('rounded-md', 'outline-none', 'cursor-pointer')
    expect(monday['data-action']).to eq(BarTooltip::COLUMN_ACTIONS)
    expect(monday['aria-label']).to eq("Seg, 06/jul: líquido R$\u00A0182,00, receitas R$\u00A0282,00, despesas R$\u00A0100,00, 5 corridas")
  end

  it 'marks a day without records as muted and announces it' do
    wednesday = page_html.find('[data-weekday="2"]')

    expect(wednesday['data-muted']).to eq('true')
    expect(wednesday['aria-label']).to eq('Qua, 08/jul: Sem lançamentos')
  end

  context 'with the days after today in the current week' do
    let(:today) { Date.new(2026, 7, 8) }
    let(:profits) { [182, 240, 0, 0, 0, 0, 0] }
    let(:best_day_index) { 1 }

    it 'leaves the future bars inert with a lighter label' do
      thursday = page_html.find('[data-weekday="3"]', visible: :all)

      expect(thursday['aria-hidden']).to eq('true')
      expect(thursday['role']).to be_nil
      expect(thursday['tabindex']).to be_nil
      expect(thursday['data-action']).to be_nil
      expect(thursday['class']).not_to include('cursor-pointer')
      expect(thursday).to have_css('span.text-slate-300', text: 'qui')
      expect(page_html).to have_css('[data-bar-tooltip-target="column"]', count: 3)
    end
  end

  context 'with days without records' do
    let(:empty_days) { [Date.new(2026, 7, 8), Date.new(2026, 7, 12)] }

    it 'announces the best day and the days without records' do
      expect(html).to include('Sexta foi o melhor dia:')
      expect(html).to include("R$\u00A0268,00")
      expect(html).to include('Quarta e domingo sem lançamentos.')
    end
  end

  context 'with a loss on monday' do
    let(:profits) { [-50, 0, 0, 0, 0, 0, 0] }
    let(:best_day_index) { nil }
    let(:negative_days) { [days[0]] }

    it 'hangs the loss of a week without profit over the whole red area' do
      fill = page_html.find('[data-weekday="0"] [data-bar-tooltip-target="fill"]')

      expect(fill['class']).to include('bg-red-300')
      expect(fill['style']).to eq('height: max(4px, calc(var(--pos) * 1.0))')
    end

    it 'flags only the negative net to tint the tooltip red' do
      expect(page_html).to have_css('[data-weekday="0"][data-negative="true"]')
      expect(page_html).to have_css("[data-weekday=\"0\"][data-net=\"-R$\u00A050,00\"]")
      expect(page_html).to have_css('[data-weekday="1"][data-negative="false"]')
    end
  end

  context 'with a day that closed in the red' do
    let(:profits) { [182, -184.77, 469.20, 156, 268, 96.97, 0] }
    let(:best_day_index) { 2 }
    let(:negative_days) { [days[1]] }
    let(:empty_days) { [Date.new(2026, 7, 12)] }

    it 'hangs a red bar below the baseline sized on the same scale as the best day' do
      tuesday = page_html.find('[data-weekday="1"]')
      fill = tuesday.find('[data-bar-tooltip-target="fill"]')
      baseline = page_html.find('.border-t.border-slate-300')
      sunday_fill = page_html.find('[data-weekday="6"] [data-bar-tooltip-target="fill"]')

      expect(page_html.find('[data-controller="bar-tooltip"]')['style']).to eq('--neg: max(8px, calc(var(--pos) * 0.394))')
      expect(fill['class']).to include('w-full', 'rounded-md', 'bg-red-300')
      expect(fill['style']).to eq('height: max(4px, calc(var(--pos) * 0.394))')
      expect(fill['data-active-classes']).to eq('bg-red-500')
      expect(fill['data-inactive-classes']).to eq('bg-red-300')
      expect(fill.find(:xpath, '..')['class']).to include('h-[var(--neg)]')
      expect(page_html.find('[data-weekday="2"] [data-bar-tooltip-target="fill"]')['style']).to eq('height: 100.0%')
      expect(page_html.find('[data-weekday="0"] [data-bar-tooltip-target="fill"]')['style']).to eq('height: 38.8%')
      expect(baseline['class']).to include('absolute', 'left-0', 'right-0', 'pointer-events-none', 'z-10')
      expect(baseline['style']).to eq('top: var(--pos)')
      expect(tuesday).to have_css('span.font-semibold.text-red-600', text: 'ter')
      expect(sunday_fill['class']).to include('bg-slate-100')
      expect(sunday_fill['style']).to eq('height: 4px')
    end

    it 'tells the negative day in red between the best day and the days without records' do
      sentence = page_html.find('p.text-slate-500.mt-3')

      expect(sentence).to have_text("Quarta foi o melhor dia: R$ 469,20. Terça fechou no negativo: -R$ 184,77. Domingo sem lançamentos.")
      expect(sentence).to have_css('strong.text-red-700', text: "-R$ 184,77")
    end
  end

  context 'when the worst day outweighs the best' do
    let(:profits) { [50, -400, 0, 0, 0, 0, 0] }
    let(:best_day_index) { 0 }
    let(:negative_days) { [days[1]] }

    it 'caps the red area at the positive area and shrinks the positive bars on the same scale' do
      expect(page_html.find('[data-controller="bar-tooltip"]')['style']).to eq('--neg: max(8px, calc(var(--pos) * 1.0))')
      expect(page_html.find('[data-weekday="1"] [data-bar-tooltip-target="fill"]')['style']).to eq('height: max(4px, calc(var(--pos) * 1.0))')
      expect(page_html.find('[data-weekday="0"] [data-bar-tooltip-target="fill"]')['style']).to eq('height: 12.5%')
    end
  end

  context 'on a week in the red' do
    let(:profits) { [-50, -100, 0, 0, 0, 0, 0] }
    let(:best_day_index) { nil }
    let(:negative_days) { [days[0], days[1]] }

    it 'scales the red bars by the worst day without a best day highlight' do
      expect(html).not_to include('bg-blue-600')
      expect(page_html.find('[data-weekday="0"] [data-bar-tooltip-target="fill"]')['style']).to eq('height: max(4px, calc(var(--pos) * 0.5))')
      expect(page_html.find('[data-weekday="1"] [data-bar-tooltip-target="fill"]')['style']).to eq('height: max(4px, calc(var(--pos) * 1.0))')
      expect(page_html).to have_css('span.font-semibold.text-red-600', count: 2)
    end

    it 'tells every day in the red in order without a best day' do
      sentence = page_html.find('p.text-slate-500.mt-3')

      expect(sentence).to have_text("Segunda e terça fecharam no negativo: -R$ 50,00 e -R$ 100,00.")
      expect(sentence).to have_css('strong.text-red-700', count: 2)
      expect(sentence).not_to have_text('melhor dia')
    end

    context 'with three days in the red' do
      let(:profits) { [-50, -100, -25, 0, 0, 0, 0] }
      let(:negative_days) { [days[0], days[1], days[2]] }

      it 'joins the values of the days in the red like a sentence' do
        sentence = page_html.find('p.text-slate-500.mt-3')

        expect(sentence).to have_text("Segunda, terça e quarta fecharam no negativo: -R$ 50,00, -R$ 100,00 e -R$ 25,00.")
      end
    end
  end

  context 'on a week without profit' do
    let(:profits) { [0, 0, 0, 0, 0, 0, 0] }
    let(:best_day_index) { nil }

    it 'omits the best day sentence when no day is profitable' do
      expect(html).not_to include('melhor dia')
    end

    context 'with three days without records' do
      let(:empty_days) { [Date.new(2026, 7, 7), Date.new(2026, 7, 9), Date.new(2026, 7, 11)] }

      it 'joins three days without records in a sentence' do
        expect(html).to include('Terça, quinta e sábado sem lançamentos.')
      end
    end

    context 'when the whole week is blank' do
      let(:empty_days) { week.range.to_a }
      let(:blank_week) { true }

      it 'says the week has no records instead of the day sentences on a blank week' do
        expect(html).to include('Nenhum lançamento nesta semana.')
        expect(html).not_to include('sem lançamentos')
      end
    end
  end
end
