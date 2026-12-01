require 'rails_helper'

RSpec.describe 'Exports', type: :system, js: true do
  let(:current_user) { create(:user) }

  before { login_as(current_user) }

  it 'keeps the export header still past the prototype back arrow while the options scroll on a phone' do
    emulate_short_phone

    visit exports_path

    title = find('h1', text: I18n.t('exports.title'))

    expect(box(title)['x'].round).to eq(54)
    expect(title).to stay_pinned_while_the_content_scrolls
    expect(page).to fit_the_phone_width
  end

  it 'gives the period chip a 44px tap area and shows the format options and recent exports on a phone' do
    export = create(:export, user: current_user, format: 'csv', period_kind: 'year', status: 'done')
    export.file.attach(io: StringIO.new('x' * 88.kilobytes), filename: 'r.csv', content_type: 'text/csv')

    visit exports_path

    period_chip = find('label', text: I18n.t('exports.period.this_month'))
    rect = box(period_chip)
    tap_center = rect['x'] + (rect['width'] / 2)
    top_hit = page.evaluate_script("document.elementFromPoint(#{tap_center}, #{rect['top'] + rect['height'] / 2 - 22 + 1})?.closest('label')?.textContent")
    bottom_hit = page.evaluate_script("document.elementFromPoint(#{tap_center}, #{rect['top'] + rect['height'] / 2 + 22 - 2})?.closest('label')?.textContent")
    format_pill = find('label', text: I18n.t('exports.format.pdf'))
    recent_row = find('p', text: '88 KB', match: :first)

    expect(rect['height']).to be < 44
    expect([top_hit, bottom_hit]).to eq([I18n.t('exports.period.this_month')] * 2)
    expect(box(format_pill)['height']).to be >= 44
    expect(recent_row).to have_text("CSV · 88 KB · #{I18n.l(Date.current, format: :day_abbr_spaced)}")
    expect(page).to have_css('p strong', text: I18n.t('exports.why.highlight'))
    expect(page).to fit_the_phone_width
  end

  it 'slides the knob of the included data toggles to the on side on a phone' do
    visit exports_path

    earnings_knob = find('label', text: I18n.t('exports.include.earnings')).find('span.bg-white', visible: :all)
    maintenances_knob = find('label', text: I18n.t('exports.include.maintenances')).find('span.bg-white', visible: :all)

    expect(earnings_knob.evaluate_script('getComputedStyle(this).translate')).to eq('20px')
    expect(maintenances_knob.evaluate_script('getComputedStyle(this).translate')).to eq('none')
    expect(page).to fit_the_phone_width
  end

  it 'heads the desktop screen with the export topbar ending in the bell without actions' do
    create(:notification, user: current_user)
    emulate_desktop_screen

    visit exports_path

    topbar = find('header', text: I18n.t('exports.desktop_title'))

    expect(topbar).to have_text(I18n.t('exports.desktop_subtitle'))
    expect(topbar.find(:link, 'Notificações, 1 não lida')).to have_css('span.bg-red-500', text: '1')
    expect(topbar).to have_no_css('span.w-px')
  end

  it 'pins the report summary beside the options with the net profit in bold on a desktop screen' do
    emulate_desktop_screen

    visit exports_path

    profit_value = find('span', exact_text: I18n.t('exports.summary.profit')).sibling('span')

    expect(computed('turbo-frame#export-summary', 'position')).to eq('sticky')
    expect(profit_value.evaluate_script('getComputedStyle(this).fontWeight')).to eq('700')
  end
end
