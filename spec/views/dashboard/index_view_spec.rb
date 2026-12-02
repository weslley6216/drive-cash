require 'rails_helper'

RSpec.describe Dashboard::IndexView, type: :component do
  let(:user) { create(:user) }
  let(:totals) do
    {
      profit: 0.0, change_percent: 0.0, profit_per_day: 0.0, days: 0,
      daily_profit_series: [], monthly_profit_series: [],
      earnings: 0.0, expenses: 0.0
    }
  end
  let(:filters) { { year: 2026, month: nil, available_years: [2026] } }

  before { allow(Current).to receive(:user).and_return(user) }

  it 'wraps page content in turbo_frame page so filter updates do not reload nav' do
    html = view_context.render(
      described_class.new(totals: totals, user: user, unread_count: 0, filters: filters,
                          recent_activity: [], categories: [])
    )

    expect(html).to include('<turbo-frame class="flex-1 flex flex-col min-h-0 safe-top sm:pt-0" id="page">')
  end

  it 'shows the account photo in the header avatar link' do
    user.avatar.attach(io: file_fixture('avatar.png').open, filename: 'avatar.png', content_type: 'image/png')

    html = view_context.render(
      described_class.new(totals: totals, user: user, unread_count: 0, filters: filters, recent_activity: [], categories: [])
    )

    expect(html).to match(%r{<a href="/account"[^>]*>\s*<img[^>]+w-9 h-9 text-sm font-semibold rounded-full object-cover})
  end

  it 'names the header avatar link for screen readers when it only holds the photo' do
    user.avatar.attach(io: file_fixture('avatar.png').open, filename: 'avatar.png', content_type: 'image/png')

    html = view_context.render(
      described_class.new(totals: totals, user: user, unread_count: 0, filters: filters, recent_activity: [], categories: [])
    )

    expect(html).to match(%r{<a href="/account"[^>]*aria-label="Conta"[^>]*>\s*<img})
  end
end
