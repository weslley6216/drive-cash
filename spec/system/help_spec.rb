require 'rails_helper'

RSpec.describe 'Help', type: :system, js: true do
  let(:current_user) { create(:user) }

  before { login_as(current_user) }

  it 'keeps the help header still past the prototype back arrow while the FAQ scrolls on a phone' do
    emulate_short_phone

    visit help_path

    title = find('h1', text: I18n.t('help.show_view.heading'))

    expect(box(title)['x'].round).to eq(54)
    expect(title).to stay_pinned_while_the_content_scrolls
    expect(page).to fit_the_phone_width
  end

  it 'opens the first answer on load and another one on tap on a phone' do
    visit help_path

    first_answer = find('p', text: I18n.t('help.show_view.faqs').first[:answer])

    click_button I18n.t('help.show_view.faqs').second[:question]

    expect(first_answer).to be_visible
    expect(page).to have_text(I18n.t('help.show_view.faqs').second[:answer])
    expect(page).to fit_the_phone_width
  end

  it 'opens the help center with the FAQ search as the first block on a phone' do
    visit help_path

    field = find_field(placeholder: I18n.t('help.show_view.search_placeholder'))
    faq_title = find('p', text: /perguntas frequentes/i)

    expect(box(field)['bottom']).to be < box(faq_title)['top']
    expect(field.evaluate_script('getComputedStyle(this).paddingLeft')).to eq('40px')
    expect(field.evaluate_script('getComputedStyle(this).borderTopLeftRadius')).to eq('12px')
    expect(page).to fit_the_phone_width
  end

  it 'narrows the FAQ to the matching question as the driver types and brings every question back when the term is erased' do
    faqs = I18n.t('help.show_view.faqs')
    visit help_path

    fill_in placeholder: I18n.t('help.show_view.search_placeholder'), with: 'tanque'

    expect(page).to have_button(faqs.last[:question])
    expect(page).to have_no_button(faqs.first[:question])
    expect(page).to fit_the_phone_width

    fill_in placeholder: I18n.t('help.show_view.search_placeholder'), with: ''

    expect(page).to have_button(faqs.first[:question])
    expect(page).to have_button(faqs.last[:question])
  end

  it 'matches the answer text ignoring case and accents and draws dividers only between visible questions' do
    faqs = I18n.t('help.show_view.faqs')
    visit help_path
    second_item = find_button(faqs.second[:question]).find(:xpath, '..')
    divider_before_filter = second_item.evaluate_script('getComputedStyle(this).borderTopWidth')

    fill_in placeholder: I18n.t('help.show_view.search_placeholder'), with: 'ODOMETRO'

    expect(divider_before_filter).to eq('1px')
    expect(page).to have_button(faqs.second[:question])
    expect(page).to have_no_button(faqs.first[:question])
    expect(second_item.evaluate_script('getComputedStyle(this).borderTopWidth')).to eq('0px')
    expect(second_item.evaluate_script('getComputedStyle(this).borderBottomWidth')).to eq('0px')
  end

  it 'tells the driver no question matched and points to the contact section until the term is erased' do
    faqs = I18n.t('help.show_view.faqs')
    visit help_path

    fill_in placeholder: I18n.t('help.show_view.search_placeholder'), with: 'pix'

    expect(page).to have_text('Nenhuma dúvida encontrada para “pix”.')
    expect(page).to have_text('Fale com a gente pelo WhatsApp ou e-mail em Fale conosco.')
    expect(page).to have_no_button(faqs.first[:question])
    expect(page).to fit_the_phone_width

    fill_in placeholder: I18n.t('help.show_view.search_placeholder'), with: ''

    expect(page).to have_no_text('Nenhuma dúvida encontrada')
    expect(page).to have_button(faqs.first[:question])
  end

  it 'heads the desktop screen with the help center topbar ending in the bell without actions' do
    create(:notification, user: current_user)
    emulate_desktop_screen

    visit help_path

    topbar = find('header', text: I18n.t('help.show_view.heading'))

    expect(topbar).to have_text('Conta · Central de ajuda')
    expect(topbar).to have_no_text(I18n.t('help.show_view.subtitle'))
    expect(topbar.find(:link, 'Notificações, 1 não lida')).to have_css('span.bg-red-500', text: '1')
    expect(topbar).to have_no_css('span.w-px')
  end

  it 'puts the FAQ search in a narrow column above the two desktop columns' do
    emulate_desktop_screen

    visit help_path

    field = find_field(placeholder: I18n.t('help.show_view.search_placeholder'))
    faq_title = find('p', text: /perguntas frequentes/i)
    contact_title = find('p', text: /fale conosco/i)

    expect(box(field)['width']).to be <= 512
    expect(box(field)['bottom']).to be < box(faq_title)['top']
    expect(box(faq_title)['top']).to eq(box(contact_title)['top'])
  end
end
