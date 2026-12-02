require 'rails_helper'

RSpec.describe History::TableComponent, type: :component do
  let(:context) { { year: 2026, month: 5, q: nil, filter: 'all' } }
  let(:earning) { create(:earning, date: Date.current, amount: 32.5, platform: 'uber', trips_count: 1) }
  let(:unpaid) { create(:expense, date: Date.current - 2, amount: 35, category: 'car_wash', vendor: 'Lava-rápido', paid: false) }
  let(:paid) { create(:expense, date: Date.current - 1, amount: 60, category: 'fuel', vendor: 'Posto Orense', paid: true) }
  let(:groups) do
    [
      { date: Date.current, items: [earning] },
      { date: Date.current - 1, items: [paid] },
      { date: Date.current - 2, items: [unpaid] }
    ]
  end
  let(:html) { view_context.render(described_class.new(groups: groups, context: context)) }

  it 'heads the columns in the design order' do
    headers = %w[date type description status amount].map { |column| I18n.t("history.index.table.#{column}") }

    expect(html.scan(%r{<th[^>]*>([^<]+)</th>}).flatten).to eq(headers)
  end

  it 'dates today, yesterday and older rows' do
    expect(html).to include(">#{I18n.t('common.today')}<")
    expect(html).to include(">#{I18n.t('common.yesterday')}<")
    expect(html).to include(">#{I18n.l(Date.current - 2, format: '%-d/%b')}<")
  end

  it 'tags each row status' do
    expect(html).to include(I18n.t('history.index.status.earning'))
    expect(html).to include(I18n.t('history.index.status.paid'))
    expect(html).to include(I18n.t('history.index.day_group.unpaid_badge'))
  end

  it 'signs and colors the amounts' do
    expect(html).to include("+R$\u00A032,50")
    expect(html).to include("−R$\u00A060,00")
  end

  it 'opens the whole row on the record detail with a chevron instead of the pencil' do
    row = Nokogiri::HTML5.fragment(html).css('tbody tr').first
    link = row.at_css('a')

    expect(row['class']).to include('relative cursor-pointer')
    expect(link['href']).to start_with("/earnings/#{earning.id}?")
    expect(link['aria-label']).to eq(I18n.t('history.index.open.earning'))
    expect(link['class']).to include('text-slate-300 after:absolute after:inset-0')
    expect(link.at_css('svg')['class']).to eq('w-4 h-4')
  end

  it 'truncates the vendor and description cell at the design width' do
    tires = create(:expense, date: Date.current, amount: 640, category: 'maintenance', vendor: 'Tenda Atacado', description: 'Pneus', paid: true)

    html = view_context.render(described_class.new(groups: [{ date: Date.current, items: [tires] }], context: context))

    expect(html).to include('<td class="px-5 py-3 text-slate-600 max-w-[260px] truncate">Tenda Atacado · Pneus</td>')
  end

  context 'with an empty focused day' do
    it 'renders an anchored amber row with the marker copy' do
      html = view_context.render(described_class.new(groups: [{ date: Date.current - 1, items: [], gap: true }], context: context))

      expect(html).to include(%(id="day-#{(Date.current - 1).iso8601}"))
      expect(html).to include('bg-amber-50/40')
      expect(html).to include(I18n.t('history.index.gap_day.title'))
      expect(html).to include(I18n.t('history.index.gap_day.table_hint'))
    end

    it 'offers Lançar ontem for yesterday, linked to a new record on that day' do
      html = view_context.render(described_class.new(groups: [{ date: Date.current - 1, items: [], gap: true }], context: context))

      expect(html).to include(">#{I18n.t('common.log_day.yesterday')}<")
      expect(html).to include(%(href="/records/new?date=#{(Date.current - 1).iso8601}"))
    end

    it 'offers Lançar DD/MM for an older day' do
      date = Date.current - 3

      html = view_context.render(described_class.new(groups: [{ date: date, items: [], gap: true }], context: context))

      expect(html).to include(">#{I18n.t('common.log_day.on', date: I18n.l(date, format: '%d/%m'))}<")
    end
  end
end
