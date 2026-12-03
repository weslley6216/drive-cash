require 'rails_helper'

RSpec.describe PillToastComponent, type: :component do
  it 'shows the message in the dark pill centered under the phone header' do
    html = view_context.render(described_class.new(payload: 'Foto removida'))

    expect(html).to include('Foto removida')
    expect(html).to include('role="status"')
    expect(html).to include('bg-slate-900 text-white text-xs font-medium px-3.5 py-2 rounded-2xl shadow-lg')
    expect(html).to include('top-[132px]')
    expect(html).to include('text-emerald-400')
    expect(html).to include('data-controller="flash"')
  end
end
