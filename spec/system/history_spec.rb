require 'rails_helper'

RSpec.describe 'History', type: :system, js: true do
  let(:current_user) { create(:user) }

  before do
    travel_to Time.zone.local(2026, 5, 22, 10, 0)
    create(:earning, user: current_user, date: Date.new(2026, 5, 22), amount: 32.5, platform: 'uber', trips_count: 1)
    create(:expense, user: current_user, date: Date.new(2026, 5, 21), amount: 10_450, category: 'maintenance',
                     description: 'Retífica do motor com troca completa de juntas', paid: true)
    login_as(current_user)
  end

  it 'starts the history title below the iOS status bar on a phone' do
    visit history_path(year: 2026, month: 5)

    title = find('h1', text: I18n.t('history.index.title'))

    expect(computed('turbo-frame#page', 'paddingTop')).to eq('16px')
    expect(box(title)['top'].round).to eq(24)
    expect(page).to fit_the_phone_width
  end

  it 'keeps the History header still while the feed scrolls on a phone' do
    (1..12).each { |day| create(:earning, user: current_user, date: Date.new(2026, 5, day), amount: 50) }
    emulate_short_phone

    visit history_path(year: 2026, month: 5)

    expect(find('h1', text: I18n.t('history.index.title'))).to stay_pinned_while_the_content_scrolls
    expect(page).to fit_the_phone_width
  end

  it 'lists the day groups with the platform badge and fits a five digit expense on a phone' do
    visit history_path(year: 2026, month: 5)

    badge = find('#day-2026-05-22 div[style*="background-color"]', text: 'Uber')

    expect(box(badge)['width'].round).to eq(40)
    expect(page).to have_text('−R$ 10.450,00')
    expect(page).to have_text("#{I18n.t('common.today')} · 22 mai".upcase)
    expect(page).to fit_the_phone_width
  end

  it 'fits the phone width in dark mode' do
    emulate_color_scheme('dark')

    visit history_path(year: 2026, month: 5)

    expect(page).to have_text('+R$ 32,50')
    expect(page).to fit_the_phone_width
  end

  it 'shows the unpaid expense with the pending badge among all records on a phone' do
    create(:expense, user: current_user, date: Date.new(2026, 5, 20), amount: 35, category: 'car_wash', paid: false)

    visit history_path(year: 2026, month: 5)

    within('#day-2026-05-20') { expect(page).to have_text(I18n.t('history.index.day_group.unpaid_badge').upcase) }
    expect(page).to have_text('R$ 10.485,00')
    expect(page).to fit_the_phone_width
  end

  it 'loads the next page below the feed without leaving the History on a phone' do
    stub_const('History::FeedService::PER_PAGE', 1)

    visit history_path(year: 2026, month: 5)
    load_more = find_link(I18n.t('history.index.load_more'))

    expect(page).to have_no_css('#day-2026-05-21')
    expect(box(load_more)['height']).to be >= 44

    load_more.click

    expect(page).to have_css('#day-2026-05-21')
    expect(page).to have_current_path(history_path(year: 2026, month: 5, page: 2))
    expect(page).to have_no_link(I18n.t('history.index.load_more'))
    expect(page).to fit_the_phone_width
  end

  it 'echoes the search term and keeps a 44px clear button when nothing matches on a phone' do
    visit history_path(year: 2026, month: 5, q: 'posto ipiranga')

    clear = find('a', text: I18n.t('empty_states.history.cta'))

    expect(page).to have_text(I18n.t('empty_states.history.description_query', query: 'posto ipiranga'))
    expect(page).to have_no_text(I18n.t('history.index.summary.net'))
    expect(box(clear)['height']).to be >= 44
    expect(page).to fit_the_phone_width
  end

  it 'shows vendor and description of a matched expense on a phone' do
    create(:expense, user: current_user, date: Date.new(2026, 5, 20), amount: 640, category: 'maintenance',
                     vendor: 'Tenda Atacado', description: 'Pneus', paid: true)

    visit history_path(year: 2026, month: 5, q: 'pneus')

    expect(page).to have_text('Tenda Atacado · Pneus')
    expect(page).to fit_the_phone_width
  end

  it 'shows the records as a table with the design column order and no FAB on a desktop screen' do
    emulate_desktop_screen

    visit history_path(year: 2026, month: 5)

    headers = all('thead th').map(&:text).reject(&:empty?)

    expect(headers).to eq(%w[date type description status amount].map { |column| I18n.t("history.index.table.#{column}").upcase })
    expect(page).to have_css('tbody tr', count: 2)
    expect(page).to have_no_css('[data-controller="fab"]', visible: true)
  end

  it 'shows vendor and description of a matched expense in a truncated cell on a desktop screen' do
    emulate_desktop_screen
    create(:expense, user: current_user, date: Date.new(2026, 5, 20), amount: 640, category: 'maintenance',
                     vendor: 'Tenda Atacado', description: 'Pneus', paid: true)

    visit history_path(year: 2026, month: 5, q: 'pneus')

    expect(page).to have_css('td.max-w-\[260px\].truncate', text: 'Tenda Atacado · Pneus')
  end

  it 'counts the records of the period in the subtitle and loads more rows below the table on a desktop screen' do
    stub_const('History::FeedService::PER_PAGE', 1)
    emulate_desktop_screen

    visit history_path(year: 2026, month: 5)

    expect(page).to have_text('2 lançamentos · maio 2026')
    expect(page).to have_no_text(I18n.t('history.index.subtitle'))
    expect(page).to have_css('tbody tr', count: 1)

    click_link I18n.t('history.index.load_more')

    expect(page).to have_css('tbody tr', count: 2)
    expect(page).to have_no_link(I18n.t('history.index.load_more'))
  end

  it 'ends the topbar with the bell after the period pill, the new record button and a divider on a desktop screen' do
    create(:notification, user: current_user)
    emulate_desktop_screen

    visit history_path(year: 2026, month: 5)

    topbar = find('header', text: I18n.t('history.index.title'))
    bell = topbar.find(:link, 'Notificações, 1 não lida')

    expect(topbar).to have_text('2 lançamentos · maio 2026')
    expect(topbar).to have_button('Maio 2026')
    expect(topbar).to have_link(I18n.t('history.index.new_record'), href: new_record_path)
    expect(bell).to have_css('span.bg-red-500', text: '1')
    expect(bell.evaluate_script('this.previousElementSibling.className')).to eq('w-px h-6 bg-slate-200')
  end

  it 'filters the period from the single month and year pill on a desktop screen' do
    create(:earning, user: current_user, date: Date.new(2026, 4, 8), amount: 50, platform: 'ifood', trips_count: 1)
    emulate_desktop_screen

    visit history_path(year: 2026, month: 5)
    click_button 'Maio 2026'
    find('[data-filter-popover-target="panel"]').click_link 'Abr'

    expect(page).to have_current_path(history_path(year: 2026, month: 4))
    expect(page).to have_button('Abril 2026')
    expect(page).to have_css('tbody tr', count: 1)
  end

  it 'switches the year inside the period popover, keeps it open and picks a month on a phone' do
    create(:earning, user: current_user, date: Date.new(2025, 11, 10), amount: 75, platform: 'ifood', trips_count: 1)

    visit history_path
    find('[data-controller="filter-popover"] button.lg\\:hidden').click
    find('[data-filter-popover-target="panel"]').click_link I18n.t('filter_component.previous_year')
    reopened = find('[data-filter-popover-target="panel"]')

    expect(page).to have_current_path(history_path(year: 2025))
    expect(reopened).to have_css('a.bg-blue-50', text: I18n.t('filter_component.all_months'))

    reopened.click_link 'Nov'

    expect(page).to have_current_path(history_path(year: 2025, month: 11))
    expect(page).to have_text('R$ 75,00')
    expect(page).to fit_the_phone_width
  end

  it 'marks the empty day with the dashed marker and rings it on a phone' do
    visit history_path(focus_day: '2026-05-20', highlight: 'day-2026-05-20')

    expect(page).to have_css('#day-2026-05-20.ring-amber-400')
    expect(page).to have_text(I18n.t('history.index.gap_day.title'))
    expect(page).to have_link(I18n.t('history.index.gap_day.log'), href: '/records/new?date=2026-05-20', exact_text: true)
    expect(page).to fit_the_phone_width
  end

  it 'opens a logged day ringed and without the marker on a phone' do
    visit history_path(focus_day: '2026-05-21', highlight: 'day-2026-05-21')

    expect(page).to have_css('#day-2026-05-21.ring-amber-400')
    expect(page).to have_no_text(I18n.t('history.index.gap_day.title'))
    expect(page).to fit_the_phone_width
  end

  it 'marks the empty day as an outlined table row with a dated button on a desktop screen' do
    emulate_desktop_screen

    visit history_path(focus_day: '2026-05-20', highlight: 'day-2026-05-20')

    expect(page).to have_css('tr#day-2026-05-20.outline-amber-400')
    expect(page).to have_css('tbody tr', count: 3)
    within('tr#day-2026-05-20') { expect(page).to have_link('Lançar 20/05', href: '/records/new?date=2026-05-20') }
  end

  it 'shows only the week behind a removable chip and returns to its month on a phone' do
    create(:earning, user: current_user, date: Date.new(2026, 5, 17), amount: 77, platform: 'uber', trips_count: 1)

    visit history_path(week: '2026-05-20')

    expect(page).to have_text('Semana de 18 a 24 de maio')
    expect(page).to have_css('[id^="day-"]', count: 2)
    expect(page).to have_no_field('q')
    expect(page).to fit_the_phone_width

    find("a[aria-label='Remover filtro da semana']").click

    expect(page).to have_current_path('/history?month=5&year=2026')
    expect(page).to have_field('q')
  end

  it 'counts the records of the week in the subtitle beside the chip on a desktop screen' do
    emulate_desktop_screen

    visit history_path(week: '2026-05-20')

    expect(page).to have_text('2 lançamentos · semana de 18 a 24 de maio')
    expect(page).to have_text('Semana de 18 a 24 de maio')
    expect(page).to have_css('tbody tr', count: 2)
  end
end
