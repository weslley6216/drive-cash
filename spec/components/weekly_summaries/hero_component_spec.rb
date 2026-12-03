require 'rails_helper'

RSpec.describe WeeklySummaries::HeroComponent, type: :component do
  let(:summary) do
    WeeklySummaries::Builder::Summary.new(
      week:           Calendars::Week.containing(Date.new(2026, 7, 6)),
      profit:         987.40,
      earnings_total: 1_512.40,
      expenses_total: 525.00,
      trips:          32,
      days_worked:    5,
      per_km:         1.31,
      days:           [],
      best_day_index: 4,
      goal:           nil,
      top_categories: [],
      empty_days:     [],
      negative_days:  [],
      blank_week:     false
    )
  end

  it 'renders profit, trips, worked days and profit per km' do
    html = view_context.render(described_class.new(summary: summary))

    expect(html).to include("R$\u00A0987,40")
    expect(html).to include('32')
    expect(html).to include('5')
    expect(html).to include("R$\u00A01,31")
  end

  it 'shows earnings and expenses under the profit' do
    page_html = Capybara.string(view_context.render(described_class.new(summary: summary)))

    expect(page_html).to have_css('span.text-emerald-700', text: "+R$\u00A01.512,40")
    expect(page_html).to have_css('span.text-red-700', text: "−R$\u00A0525,00")
    expect(page_html).to have_text('receitas')
    expect(page_html).to have_text('despesas')
  end

  it 'shows a dash when profit per km is unknown' do
    html = view_context.render(described_class.new(summary: summary.with(per_km: nil)))

    expect(html).to include(I18n.t('weekly_summaries.show.empty_value'))
  end
end
