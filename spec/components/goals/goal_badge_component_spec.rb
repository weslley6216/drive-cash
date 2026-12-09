require 'rails_helper'

RSpec.describe Goals::GoalBadgeComponent, type: :component do
  let(:html) do
    view_context.render(described_class.new(text:    '✅ Meta batida',
                                            colors:  'bg-emerald-50 border-emerald-200 text-emerald-700',
                                            size:    :compact,
                                            spacing: 'mt-1',
                                            icon:    PhlexIcons::Lucide::Check))
  end

  it 'renders the text inside a bordered rounded pill with the given colors after the spacing' do
    expect(html).to include('class="mt-1 px-2.5 py-1.5 gap-1.5 border rounded-lg inline-flex items-center bg-emerald-50 border-emerald-200 text-emerald-700"')
    expect(html).to include('<span class="text-xs font-medium">✅ Meta batida</span>')
  end

  it 'sizes the icon for the compact pill' do
    expect(html).to include('w-3 h-3')
  end

  it 'grows the box, icon and text for the wide pill' do
    output = view_context.render(described_class.new(text: 'Acompanhando…', colors: 'bg-slate-50', size: :wide,
                                                     spacing: 'mt-4', icon: PhlexIcons::Lucide::Clock))

    expect(output).to include('class="mt-4 px-3 py-2 gap-2 border rounded-lg inline-flex items-center bg-slate-50"')
    expect(output).to include('w-3.5 h-3.5')
    expect(output).to include('<span class="text-sm font-medium">Acompanhando…</span>')
  end

  it 'draws the icon with a bold stroke only when one is given' do
    without_icon = view_context.render(described_class.new(text: '❌ Meta não batida', colors: 'bg-rose-50',
                                                           size: :compact, spacing: 'mt-3'))

    expect(html.scan('<svg').size).to eq(1)
    expect(html).to include('stroke-width="2.5"')
    expect(without_icon.scan('<svg').size).to eq(0)
  end
end
