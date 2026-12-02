require 'rails_helper'

RSpec.describe 'Chat voice panel', type: :system, js: true do
  let(:current_user) { create(:user) }
  let(:received_messages) { Queue.new }
  let(:received_uploads) { Queue.new }
  let(:transcriptions) { Queue.new }
  let(:parser) { instance_double(Ai::ParserService, call: { type: :text, content: 'Anotado, chefe!' }) }

  before do
    allow(Ai::ParserService).to receive(:new) do |messages:, **|
      received_messages << messages.last[:content]
      parser
    end
    allow(Llm::Client).to receive(:transcribe) do |audio:|
      received_uploads << [audio.original_filename, audio.read]
      transcriptions.pop(timeout: 10)
    end
    install_fake_microphone
    login_as(current_user)
  end

  it 'opens the voice panel before the microphone starts recording and waits with the hint on a phone' do
    visit chat_root_path

    find('button[aria-label="Falar"]').click
    wait_until { page.evaluate_script('window.__recorders') == 1 }

    expect(page).to have_css('[role="dialog"][aria-label="Caju ouvindo"]', visible: true)
    expect(page.evaluate_script('window.__recorder.panelOpenAtStart')).to be(true)
    expect(page).to have_css('[data-speech-target="phaseLabel"]', text: 'OUVINDO')
    expect(page).to have_text('Fale agora, ex.: “abasteci 80 no Orense”')
    expect(page).to have_css('[data-speech-target="timer"]', text: '0:00')
    expect(page).to have_css('[data-speech-target="wave"] span', count: 40)
    expect(page).to have_no_css('[data-speech-target="wave"] .bg-violet-600')
    expect(page).to fit_the_phone_width
  end

  it 'ignores a tap on the mic while the previous message is still waiting for a reply' do
    release_answer = Queue.new
    allow(parser).to receive(:call) do
      release_answer.pop(timeout: 10)
      { type: :text, content: 'Anotado, chefe!' }
    end
    visit chat_root_path
    fill_in 'message', with: 'abasteci 50'
    find('button[type="submit"]').click
    expect(page).to have_css('#chat_typing')

    find('button[aria-label="Falar"]').click

    expect(page).to have_no_css('[role="dialog"]')

    release_answer << true

    expect(page).to have_text('Anotado, chefe!')
    find('button[aria-label="Falar"]').click

    expect(page).to have_css('[role="dialog"]', visible: true)
  end

  it 'transcribes the recording after send and sends the text with a microphone bubble on a phone' do
    visit chat_root_path
    find('button[aria-label="Falar"]').click
    speak_loudly

    expect(page).to have_css('[data-speech-target="wave"] .bg-violet-600')

    click_button 'Enviar'

    expect(page).to have_css('[data-speech-target="phaseLabel"]', text: 'TRANSCREVENDO')
    expect(page).to have_no_text('Fale agora')
    expect(page).to have_no_css('[data-speech-target="wave"] .bg-violet-600')
    expect(received_uploads.pop(timeout: 5)).to eq(['voice.webm', 'fake-audio'])

    transcriptions << 'abasteci 80 no Orense'

    expect(page).to have_css('[data-speech-target="phaseLabel"].text-emerald-600', text: 'ENTENDI')
    expect(page).to have_css('[data-speech-target="transcript"]', text: 'abasteci 80 no Orense')
    expect(page).to have_css('[data-speech-target="checkIcon"]', visible: true)
    expect(page).to have_no_css('[role="dialog"]')
    expect(page).to have_css('#chat_messages .bg-blue-600 .text-white\/80')
    expect(page).to have_css('#chat_messages .bg-blue-600', text: 'abasteci 80 no Orense')
    expect(received_messages.pop(timeout: 5)).to eq('abasteci 80 no Orense')
    expect(page).to have_text('Anotado, chefe!')
    expect(page).to fit_the_phone_width
  end

  it 'keeps the microphone icon full size and apart from a wrapped spoken text before and after a reload on a phone' do
    icon_and_text_script = <<~JS
      (() => {
        const bubble = Array.from(document.querySelectorAll('#chat_messages .bg-blue-600')).pop()
        const icon = bubble.querySelector('svg').getBoundingClientRect()
        const range = document.createRange()
        range.selectNodeContents(bubble)
        const text = Array.from(range.getClientRects()).filter((rect) => rect.left > icon.left + 1)
        return [Math.round(icon.width), Math.round(Math.min(...text.map((rect) => rect.left)) - icon.right)]
      })()
    JS
    transcriptions << 'Ah, outra coisa, eu fiz uma rota na Shopee hoje de R$245,00.'
    visit chat_root_path
    find('button[aria-label="Falar"]').click

    click_button 'Enviar'

    expect(page).to have_text('Anotado, chefe!')
    expect(page.evaluate_script(icon_and_text_script)).to eq([13, 6])

    visit chat_root_path

    expect(page).to have_css('#chat_messages .bg-blue-600', text: 'rota na Shopee')
    expect(page.evaluate_script(icon_and_text_script)).to eq([13, 6])
  end

  it 'records a fresh take on every tap and releases the microphone after each one on a phone' do
    visit chat_root_path

    ['abasteci 80', 'lavei o carro 30', 'paguei 12 de pedágio'].each do |spoken_text|
      transcriptions << spoken_text
      find('button[aria-label="Falar"]').click
      click_button 'Enviar'
      expect(page).to have_css('#chat_messages .bg-blue-600', text: spoken_text)
      expect(page).to have_no_css('#chat_typing')
    end

    expect(page).to have_css('#chat_messages .bg-blue-600 .text-white\/80', count: 3)
    expect(page.evaluate_script('window.__recorders')).to eq(3)
    expect(page.evaluate_script('window.__stoppedTracks')).to eq(3)
  end

  it 'stops at the time cap and transcribes on its own on a phone' do
    visit chat_root_path
    cap_recording_at(1)
    transcriptions << 'abasteci 80'

    find('button[aria-label="Falar"]').click

    expect(received_messages.pop(timeout: 5)).to eq('abasteci 80')
    expect(page).to have_css('#chat_messages .bg-blue-600', text: 'abasteci 80')
  end

  it 'discards the recording with the trash button and releases the microphone on a phone' do
    visit chat_root_path
    find('button[aria-label="Falar"]').click
    wait_until { page.evaluate_script('window.__recorders') == 1 }

    click_button 'Descartar'

    expect(page).to have_no_css('[role="dialog"]')
    expect(page).to have_field('message', with: '')
    expect(page.evaluate_script('window.__stoppedTracks')).to eq(1)
    expect(Llm::Client).not_to have_received(:transcribe)
    expect(Ai::ParserService).not_to have_received(:new)
  end

  it 'cancels when the dimmed background is tapped on a phone' do
    visit chat_root_path
    find('button[aria-label="Falar"]').click

    find('[data-speech-target="backdrop"]').click(x: 20, y: 20)

    expect(page).to have_no_css('[role="dialog"]')
    expect(page).to have_no_css('#chat_messages .bg-blue-600')
    expect(Llm::Client).not_to have_received(:transcribe)
  end

  it 'drops the transcription when discarded while it is still running on a phone' do
    visit chat_root_path
    find('button[aria-label="Falar"]').click
    click_button 'Enviar'
    expect(page).to have_css('[data-speech-target="phaseLabel"]', text: 'TRANSCREVENDO')
    received_uploads.pop(timeout: 5)

    click_button 'Descartar'
    transcriptions << 'abasteci 80'

    expect(page).to have_no_css('[role="dialog"]')

    transcriptions << 'lavei o carro 30'
    find('button[aria-label="Falar"]').click
    click_button 'Enviar'

    expect(received_messages.pop(timeout: 5)).to eq('lavei o carro 30')
    expect(page).to have_css('#chat_messages .bg-blue-600', count: 1)
  end

  it 'stays open and listening when the mic is tapped again before a cancel finishes closing it' do
    visit chat_root_path
    find('button[aria-label="Falar"]').click

    find('[data-speech-target="backdrop"]').click(x: 20, y: 20)
    find('button[aria-label="Falar"]').click
    page.execute_script(
      "document.querySelector('[data-speech-target=\"sheet\"]').dispatchEvent(new Event('transitionend'))"
    )

    expect(page).to have_css('[role="dialog"][aria-label="Caju ouvindo"]', visible: true)
  end

  it 'closes the panel and warns that nothing was heard for four seconds on a phone' do
    visit chat_root_path
    transcriptions << ''
    find('button[aria-label="Falar"]').click

    click_button 'Enviar'

    expect(page).to have_no_css('[role="dialog"]')
    expect(page).to have_css('[role="status"]', text: 'Não ouvi nada. Toque no microfone e fale de novo.')
    expect(page).to have_no_css('#chat_messages .bg-blue-600')
    expect(Ai::ParserService).not_to have_received(:new)
    expect(page).to fit_the_phone_width
    expect(page).to have_no_css('[role="status"]', wait: 6)
  end

  it 'treats an empty recording as silence without uploading it on a phone' do
    visit chat_root_path
    record_nothing
    find('button[aria-label="Falar"]').click

    click_button 'Enviar'

    expect(page).to have_css('[role="status"]', text: 'Não ouvi nada.')
    expect(Llm::Client).not_to have_received(:transcribe)
  end

  it 'warns that the transcription failed when Groq is out of quota on a phone' do
    allow(Llm::Client).to receive(:transcribe).and_raise(Llm::QuotaExhaustedError, 'audio seconds per day (ASD)')
    visit chat_root_path
    find('button[aria-label="Falar"]').click

    click_button 'Enviar'

    expect(page).to have_no_css('[role="dialog"]')
    expect(page).to have_css('[role="status"]', text: 'Não consegui transcrever agora. Tente de novo ou digite.')
    expect(page).to have_no_css('#chat_messages .bg-blue-600')
    expect(page).to fit_the_phone_width
  end

  it 'warns that the microphone is blocked when permission is denied on a phone' do
    visit chat_root_path
    deny_microphone

    find('button[aria-label="Falar"]').click

    expect(page).to have_no_css('[role="dialog"]')
    expect(page).to have_css('[role="status"]', text: 'Microfone bloqueado. Libere nas configurações do navegador.')
    expect(page.evaluate_script('window.__recorders')).to eq(0)
  end

  it 'shows the monthly limit instead of transcribing when the Caju is used up on a phone' do
    create(:caju_usage, user: current_user, messages_count: CajuUsage::MONTHLY_LIMIT)
    visit chat_root_path
    find('button[aria-label="Falar"]').click

    click_button 'Enviar'

    expect(page).to have_no_css('[role="dialog"]')
    expect(page).to have_text(I18n.t('chat.limit.reached', limit: CajuUsage::MONTHLY_LIMIT))
    expect(Llm::Client).not_to have_received(:transcribe)
    expect(page).to fit_the_phone_width
  end

  it 'hides the mic when the browser cannot record audio on a phone' do
    remove_media_recorder

    visit chat_root_path

    expect(page).to have_css('textarea[name="message"]')
    expect(page).to have_no_css('button[aria-label="Falar"]')
  end

  it 'keeps the panel still when the phone asks for reduced motion' do
    emulate_reduced_motion('reduce')
    visit chat_root_path
    find('button[aria-label="Falar"]').click

    speak_loudly

    expect(computed('[data-speech-target="sheet"]', 'transitionDuration')).to eq('0s')
    expect(computed('[data-speech-target="phaseDot"]', 'animationName')).to eq('none')
    expect(page).to have_css('[data-speech-target="wave"] .bg-violet-600')
  end

  it 'pins the panel to the bottom of the chat column and cancels with Esc on a desktop' do
    emulate_desktop_screen
    visit chat_root_path
    find('button[aria-label="Falar"]').click

    panel = find('[role="dialog"]')
    wait_for_sheet_transition

    expect(box(panel)['width'].round).to eq(672)
    expect(box(panel)['left'].round).to eq(304)
    expect(box(panel)['bottom'].round).to eq(800)

    page.send_keys(:escape)

    expect(page).to have_no_css('[role="dialog"]')
    expect(page).to have_no_css('#chat_messages .bg-blue-600')
    expect(Llm::Client).not_to have_received(:transcribe)
  end

  it 'sends the recording with Enter on a desktop' do
    emulate_desktop_screen
    visit chat_root_path
    transcriptions << 'abasteci 80 no Orense'
    find('button[aria-label="Falar"]').click
    wait_until { page.evaluate_script('window.__recorders') == 1 }

    page.send_keys(:enter)

    expect(received_messages.pop(timeout: 5)).to eq('abasteci 80 no Orense')
    expect(page).to have_css('#chat_messages .bg-blue-600 .text-white\/80')
    expect(page).to have_css('#chat_messages .bg-blue-600', count: 1)
  end

  it 'releases the microphone when the page navigates away while the panel is still recording' do
    visit chat_root_path
    find('button[aria-label="Falar"]').click
    wait_until { page.evaluate_script('window.__recorders') == 1 }

    page.execute_script("document.querySelector(\"a[href='#{root_path}']\").click()")

    expect(page).to have_current_path(root_path)
    expect(page.evaluate_script('window.__stoppedTracks')).to eq(1)
  end
end
