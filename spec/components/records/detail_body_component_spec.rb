require 'rails_helper'

RSpec.describe Records::DetailBodyComponent, type: :component do
  let(:expense) do
    build(:expense, category: 'maintenance', amount: 1240, paid: false, date: Date.new(2026, 7, 1),
                    vendor: 'Tenda Atacado', description: nil, created_at: Time.zone.local(2026, 7, 1, 12, 54))
  end
  let(:page) { Nokogiri::HTML5.fragment(view_context.render(described_class.new(detail: Records::Details.for(expense)))) }

  it 'tops the receipt with the large category tile, the red amount and the pending pill' do
    expect(page.at_css('div.w-12.h-12.rounded-xl.bg-red-50.text-red-600')).to be_present
    expect(page.at_css('p.text-3xl.font-bold.tracking-tight.tabular-nums.text-red-700').text).to eq("−R$ 1.240,00")
    expect(page.at_css('span.rounded-full.border.text-amber-700.bg-amber-100.border-amber-200').text).to eq(I18n.t('records.show_view.status.pending'))
  end

  it 'lists only the filled fields as label and value rows' do
    expect(page.at_css('dl')['class']).to eq('mt-5 rounded-xl border border-slate-200 bg-white px-4 divide-y divide-slate-100')
    expect(page.css('dl dt').map(&:text)).to eq(%w[Data Estabelecimento])
    expect(page.css('dl dd').map(&:text)).to eq(['Quarta-feira, 1 jul 2026', 'Tenda Atacado'])
  end

  it 'closes with the registration line' do
    expect(page.at_css('p.text-xs.text-slate-400.text-center').text).to eq('Registrado em 1 jul 2026 às 12:54')
  end

  context 'with an earning' do
    let(:earning) { build(:earning, platform: 'uber', amount: 175, created_at: Time.zone.local(2026, 5, 20, 19, 30)) }
    let(:page) { Nokogiri::HTML5.fragment(view_context.render(described_class.new(detail: Records::Details.for(earning)))) }

    it 'shows the platform badge, the emerald plus amount and the received pill' do
      expect(page.at_css('div.w-12.h-12.rounded-xl').text).to eq('Uber')
      expect(page.at_css('p.text-3xl').text).to eq("+R$ 175,00")
      expect(page.at_css('span.text-emerald-700.bg-emerald-50.border-emerald-200').text).to eq(I18n.t('records.show_view.status.received'))
    end
  end
end
