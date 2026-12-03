require 'rails_helper'

RSpec.describe 'Profile', type: :system, js: true do
  let(:current_user) { create(:user) }

  before { login_as(current_user) }

  it 'keeps the personal data header still past the prototype back arrow while the form scrolls on a phone' do
    emulate_short_phone

    visit edit_profile_path

    title = find('h1', text: I18n.t('profiles.edit_view.heading'))

    expect(box(title)['x'].round).to eq(54)
    expect(title).to stay_pinned_while_the_content_scrolls
    expect(page).to fit_the_phone_width
  end

  it 'puts the 32px camera button on the bottom-right corner of the 84px avatar on a phone' do
    visit edit_profile_path

    camera = find("label[for='avatar-input'][aria-label='#{I18n.t('profiles.edit_view.change_photo')}']")
    avatar = box(camera.find(:xpath, '..'))
    button = box(camera)

    expect(button['width'].round).to eq(32)
    expect(avatar['width'].round).to eq(84)
    expect((button['x'] + button['width'] - avatar['x'] - avatar['width']).round).to eq(4)
    expect((button['y'] + button['height'] - avatar['y'] - avatar['height']).round).to eq(4)
    expect(page).to fit_the_phone_width
  end

  it 'flattens a translucent photo on white instead of black when it is resized to JPEG' do
    visit edit_profile_path

    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true
    click_button I18n.t('profiles.edit_view.use_photo')
    photo = find('img[data-avatar-draft-target="preview"]')

    red = photo.evaluate_async_script(<<~JS)
      const done = arguments[0]
      const canvas = document.createElement('canvas')
      canvas.width = 1
      canvas.height = 1
      const draw = () => {
        canvas.getContext('2d').drawImage(this, 0, 0, 1, 1)
        done(canvas.getContext('2d').getImageData(0, 0, 1, 1).data[0])
      }
      this.complete ? draw() : this.addEventListener('load', draw)
    JS

    expect(red).to be > 100
  end

  it 'frames the chosen photo full screen on a phone with the circular mask and the zoom controls' do
    visit edit_profile_path

    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar_split.png'), make_visible: true

    dialog = find('[role="dialog"].bg-slate-950', text: I18n.t('profiles.edit_view.crop_title'))
    expect(dialog).to have_text(I18n.t('profiles.edit_view.crop_hint_phone'))
    expect(box(dialog)['width'].round).to eq(390)
    expect(box(dialog)['height'].round).to eq(844)
    expect(box(dialog.find('[data-avatar-crop-target="mask"]'))['width'].round).to eq(304)
    expect(dialog).to have_button(I18n.t('profiles.edit_view.zoom_out'))
    expect(dialog).to have_button(I18n.t('profiles.edit_view.use_photo'))
    expect(page).to fit_the_phone_width
  end

  it 'crops the part of the photo dragged into the circle' do
    visit edit_profile_path
    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar_split.png'), make_visible: true
    area = find('[data-avatar-crop-target="area"]')
    center = box(area)
    start_x = center['x'] + (center['width'] / 2)
    start_y = center['y'] + (center['height'] / 2)
    page.execute_script(<<~JS, area, start_x, start_y, start_x + 150, start_y)
      const [element, startX, startY, endX, endY] = arguments
      const fire = (type, x, y) => element.dispatchEvent(new PointerEvent(type, { bubbles: true, clientX: x, clientY: y, pointerId: 1 }))
      fire('pointerdown', startX, startY)
      fire('pointermove', endX, endY)
      fire('pointerup', endX, endY)
    JS

    click_button I18n.t('profiles.edit_view.use_photo')

    photo = find('img[data-avatar-draft-target="preview"]')
    red, blue = photo.evaluate_async_script(<<~JS)
      const done = arguments[0]
      const canvas = document.createElement('canvas')
      canvas.width = 1
      canvas.height = 1
      const draw = () => {
        canvas.getContext('2d').drawImage(this, 0, 0, 1, 1)
        const pixel = canvas.getContext('2d').getImageData(0, 0, 1, 1).data
        done([pixel[0], pixel[2]])
      }
      this.complete ? draw() : this.addEventListener('load', draw)
    JS
    expect(red).to be > 200
    expect(blue).to be < 60
  end

  it 'keeps the photo still when one finger of a pinch lifts and the other goes on dragging' do
    visit edit_profile_path
    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar_split.png'), make_visible: true
    area = find('[data-avatar-crop-target="area"]')
    center_x = box(area)['x'] + (box(area)['width'] / 2)
    center_y = box(area)['y'] + (box(area)['height'] / 2)

    page.execute_script(<<~JS, area, center_x, center_y)
      const [element, centerX, centerY] = arguments
      const fire = (type, pointerId, x) => element.dispatchEvent(new PointerEvent(type, { bubbles: true, clientX: x, clientY: centerY, pointerId }))
      fire('pointerdown', 1, centerX)
      fire('pointerdown', 2, centerX + 100)
      fire('pointermove', 2, centerX + 140)
      fire('pointerup', 1, centerX)
      fire('pointermove', 2, centerX + 141)
    JS

    expect(find_field(I18n.t('profiles.edit_view.zoom')).value).to eq('40')
    expect(find('[data-avatar-crop-target="image"]')[:style]).to include('translate(calc(-50% + 1px), calc(-50% + 0px))')
  end

  it 'zooms the photo in steps of ten with the 44px plus and minus buttons beside the slider' do
    visit edit_profile_path
    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar_split.png'), make_visible: true
    click_button I18n.t('profiles.edit_view.zoom_in')
    click_button I18n.t('profiles.edit_view.zoom_in')

    click_button I18n.t('profiles.edit_view.zoom_out')

    expect(find_field(I18n.t('profiles.edit_view.zoom')).value).to eq('10')
    expect(find('[data-avatar-crop-target="image"]')[:style]).to match(/scale\(1\.3\d*\)/)
    expect(box(find_button(I18n.t('profiles.edit_view.zoom_in')))['width'].round).to eq(44)
  end

  it 'closes the framing without uploading when Cancelar is tapped' do
    visit edit_profile_path
    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true

    click_button I18n.t('profiles.edit_view.cancel')

    expect(page).to have_no_css('[role="dialog"]', text: I18n.t('profiles.edit_view.crop_title'))
    expect(find('#avatar-input', visible: :all).value).to eq('')
    expect(current_user.reload.avatar).not_to be_attached
  end

  it 'frames the photo in a 400px modal that closes on the X on the desktop' do
    emulate_desktop_screen
    visit edit_profile_path
    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true
    dialog = find('[role="dialog"]', text: I18n.t('profiles.edit_view.crop_title'))
    expect(box(dialog)['width'].round).to eq(400)
    expect(dialog).to have_text(I18n.t('profiles.edit_view.crop_hint_desktop'))

    dialog.click_button I18n.t('profiles.edit_view.close')

    expect(page).to have_no_css('[role="dialog"]', text: I18n.t('profiles.edit_view.crop_title'))
    expect(current_user.reload.avatar).not_to be_attached
  end

  it 'closes the framing on Usar foto and shows the crop as a blue-ringed preview without a request on a phone' do
    visit edit_profile_path
    page.execute_script("document.body.dataset.stayed = 'yes'")
    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true

    click_button I18n.t('profiles.edit_view.use_photo')

    expect(page).to have_no_css('[role="dialog"]', text: I18n.t('profiles.edit_view.crop_title'))
    expect(page).to have_css('img.ring-2.ring-blue-500[data-avatar-draft-target="preview"][src^="blob:"]')
    expect(page).to have_css('p.text-blue-600', text: I18n.t('profiles.edit_view.new_photo_pending'))
    expect(page).to have_button(I18n.t('profiles.edit_view.discard_preview'))
    expect(page).to have_css('body[data-stayed="yes"]')
    expect(current_user.reload.avatar).not_to be_attached
    expect(page).to fit_the_phone_width
  end

  it 'closes the 400px modal on Usar foto and shows the preview on the desktop' do
    emulate_desktop_screen
    visit edit_profile_path
    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true

    click_button I18n.t('profiles.edit_view.use_photo')

    expect(page).to have_no_css('[role="dialog"]', text: I18n.t('profiles.edit_view.crop_title'))
    expect(page).to have_css('img.ring-2.ring-blue-500[data-avatar-draft-target="preview"]')
    expect(page).to have_text(I18n.t('profiles.edit_view.new_photo_pending'))
    expect(find('header', text: I18n.t('profiles.edit_view.heading'))).to have_button(I18n.t('profiles.edit_view.save'), disabled: false)
    expect(current_user.reload.avatar).not_to be_attached
  end

  it 'enables Salvar alterações for the pending photo and sends it with the fields ending in Salvo! on a phone' do
    visit edit_profile_path
    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true
    click_button I18n.t('profiles.edit_view.use_photo')
    expect(page).to have_button(I18n.t('profiles.edit_view.save'), disabled: false)
    fill_in I18n.t('profiles.edit_view.name'), with: 'Joana Motorista'

    click_button I18n.t('profiles.edit_view.save')

    expect(page).to have_css('#profile-form button.bg-emerald-500', text: I18n.t('profiles.edit_view.saved'))
    expect(page).to have_css("img.object-cover[src*='/rails/active_storage/blobs/redirect/']")
    expect(current_user.reload.avatar.blob.content_type).to eq('image/jpeg')
    expect(current_user.name).to eq('Joana Motorista')
    expect(page).to fit_the_phone_width
  end

  it 'discards the preview on the X and disables Salvar alterações again when nothing else changed' do
    visit edit_profile_path
    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true
    click_button I18n.t('profiles.edit_view.use_photo')
    expect(page).to have_button(I18n.t('profiles.edit_view.save'), disabled: false)

    click_button I18n.t('profiles.edit_view.discard_preview')

    expect(page).to have_no_css('img[data-avatar-draft-target="preview"]')
    expect(page).to have_no_text(I18n.t('profiles.edit_view.new_photo_pending'))
    expect(page).to have_button(I18n.t('profiles.edit_view.save'), disabled: true)
    expect(find('#avatar-input', visible: :all).value).to eq('')
  end

  it 'keeps the earlier preview when a second framing is cancelled' do
    visit edit_profile_path
    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true
    click_button I18n.t('profiles.edit_view.use_photo')
    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar_split.png'), make_visible: true

    click_button I18n.t('profiles.edit_view.cancel')

    expect(page).to have_css('img[data-avatar-draft-target="preview"]')
    expect(find('#avatar-input', visible: :all).value).to end_with('avatar.jpg')
    expect(page).to have_button(I18n.t('profiles.edit_view.save'), disabled: false)
  end

  it 'drops the pending photo when the screen is left without saving' do
    visit edit_profile_path
    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true
    click_button I18n.t('profiles.edit_view.use_photo')
    expect(page).to have_css('img[data-avatar-draft-target="preview"]')

    visit edit_profile_path

    expect(page).to have_no_css('img[data-avatar-draft-target="preview"]')
    expect(page).to have_button(I18n.t('profiles.edit_view.save'), disabled: true)
    expect(current_user.reload.avatar).not_to be_attached
  end

  it 'shows the type error inline under the avatar right away without a request and leaves nothing pending' do
    visit edit_profile_path
    page.execute_script("document.body.dataset.stayed = 'yes'")

    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('Gemfile'), make_visible: true

    expect(page).to have_css('p.text-red-600[data-avatar-draft-target="error"]', text: 'Foto deve ser JPG, PNG ou WebP')
    expect(page).to have_no_css('[role="dialog"]', text: I18n.t('profiles.edit_view.crop_title'))
    expect(page).to have_css('body[data-stayed="yes"]')
    expect(page).to have_button(I18n.t('profiles.edit_view.save'), disabled: true)
    expect(find('#avatar-input', visible: :all).value).to eq('')
    expect(page).to fit_the_phone_width
  end

  context 'with a photo' do
    let(:current_user) { create(:user, name: 'Joana Motorista') }

    before { current_user.avatar.attach(io: file_fixture('avatar.png').open, filename: 'avatar.png', content_type: 'image/png') }

    it 'puts the 28px remove X on the top-right corner of the 84px avatar on a phone' do
      visit edit_profile_path

      remove = find_button(I18n.t('profiles.edit_view.remove_photo'))
      avatar = box(find("label[aria-label='#{I18n.t('profiles.edit_view.choose_photo')}']"))
      button = box(remove)
      expect(button['width'].round).to eq(28)
      expect((button['x'] + button['width'] - avatar['x'] - avatar['width']).round).to eq(4)
      expect((avatar['y'] - button['y']).round).to eq(4)
      expect(page).to fit_the_phone_width
    end

    it 'leaves 8px above the avatar so the X and the preview ring are not cut by the scrolling area on a phone' do
      visit edit_profile_path

      avatar = box(find("label[aria-label='#{I18n.t('profiles.edit_view.choose_photo')}']"))
      content = box(find('#screen-content'))
      button = box(find_button(I18n.t('profiles.edit_view.remove_photo')))
      expect((avatar['y'] - content['y']).round).to eq(8)
      expect(button['y']).to be >= content['y']
    end

    it 'swaps the photo straight from the camera without a menu in between' do
      visit edit_profile_path

      attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true

      expect(page).to have_css('[role="dialog"]', text: I18n.t('profiles.edit_view.crop_title'))
    end

    it 'brings the saved photo back when the preview is discarded' do
      visit edit_profile_path
      attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true
      click_button I18n.t('profiles.edit_view.use_photo')

      click_button I18n.t('profiles.edit_view.discard_preview')

      expect(page).to have_css("img.object-cover[src*='/rails/active_storage/blobs/redirect/']")
      expect(page).to have_button(I18n.t('profiles.edit_view.remove_photo'))
      expect(page).to have_button(I18n.t('profiles.edit_view.save'), disabled: true)
    end

    it 'leaves the removal pending on the X with the initial and keeps the photo saved on a phone' do
      visit edit_profile_path

      click_button I18n.t('profiles.edit_view.remove_photo')

      expect(page).to have_css("label[aria-label='#{I18n.t('profiles.edit_view.choose_photo')}']", text: 'J')
      expect(page).to have_no_css("img.object-cover[src*='/rails/active_storage/blobs/redirect/']")
      expect(page).to have_css('p.text-blue-600', text: I18n.t('profiles.edit_view.photo_removal_pending'))
      expect(page).to have_no_button(I18n.t('profiles.edit_view.remove_photo'))
      expect(page).to have_button(I18n.t('profiles.edit_view.save'), disabled: false)
      expect(current_user.reload.avatar).to be_attached
      expect(page).to fit_the_phone_width
    end

    it 'removes the photo only on Salvar alterações and then shows Foto removida centered under the header on a phone' do
      visit edit_profile_path
      click_button I18n.t('profiles.edit_view.remove_photo')

      click_button I18n.t('profiles.edit_view.save')

      pill = find('[role="status"] div', text: I18n.t('profiles.update.photo_removed'))
      expect(page).to have_css('#profile-form button.bg-emerald-500', text: I18n.t('profiles.edit_view.saved'))
      expect((box(pill)['x'] + (box(pill)['width'] / 2)).round).to eq(195)
      expect(box(pill)['y'].round).to eq(132)
      expect(page).to have_no_text(I18n.t('profiles.edit_view.photo_removal_pending'))
      expect(current_user.reload.avatar).not_to be_attached
      expect(page).to fit_the_phone_width
    end

    it 'removes the photo with the desktop topbar save after the X' do
      emulate_desktop_screen
      visit edit_profile_path
      click_button I18n.t('profiles.edit_view.remove_photo')
      expect(page).to have_text(I18n.t('profiles.edit_view.photo_removal_pending'))

      find('header', text: I18n.t('profiles.edit_view.heading')).click_button(I18n.t('profiles.edit_view.save'))

      expect(page).to have_text(I18n.t('profiles.update.photo_removed'))
      expect(current_user.reload.avatar).not_to be_attached
    end

    it 'keeps the saved photo when only the name is saved' do
      visit edit_profile_path
      fill_in I18n.t('profiles.edit_view.name'), with: 'Joana Silva'

      click_button I18n.t('profiles.edit_view.save')

      expect(page).to have_css('#profile-form button.bg-emerald-500', text: I18n.t('profiles.edit_view.saved'))
      expect(current_user.reload.avatar.filename.to_s).to eq('avatar.png')
    end
  end

  it 'opens with the save button disabled in slate until a field changes on a phone' do
    visit edit_profile_path

    expect(page).to have_button(I18n.t('profiles.edit_view.save'), disabled: true)
    expect(computed('#profile-form button[data-save-state-target="idle"]', 'cursor')).to eq('not-allowed')
    expect(computed('#profile-form button[data-save-state-target="idle"]', 'backgroundColor')).to eq('rgb(226, 232, 240)')
    expect(computed('#profile-form button[data-save-state-target="idle"]', 'color')).to eq('rgb(148, 163, 184)')
    expect(page).to fit_the_phone_width
  end

  it 'enables the save button when the phone changes and disables it again when the change is undone' do
    visit edit_profile_path
    fill_in I18n.t('profiles.edit_view.phone'), with: '(21) 90000-0000'
    expect(page).to have_button(I18n.t('profiles.edit_view.save'), disabled: false)

    fill_in I18n.t('profiles.edit_view.phone'), with: '(11) 98765-4321'

    expect(page).to have_button(I18n.t('profiles.edit_view.save'), disabled: true)
    expect(page).to fit_the_phone_width
  end

  it 'enables the save button when the name changes' do
    visit edit_profile_path

    fill_in I18n.t('profiles.edit_view.name'), with: 'Joana Motorista'

    expect(page).to have_button(I18n.t('profiles.edit_view.save'), disabled: false)
    expect(computed('#profile-form button[data-save-state-target="idle"]', 'cursor')).to eq('pointer')
  end

  it 'opens with the save button disabled on the desktop topbar' do
    emulate_desktop_screen

    visit edit_profile_path

    topbar = find('header', text: I18n.t('profiles.edit_view.heading'))
    expect(topbar).to have_button(I18n.t('profiles.edit_view.save'), disabled: true)
    expect(computed('header button[data-save-state-target="idle"]', 'cursor')).to eq('not-allowed')
  end

  it 'keeps the save button enabled after a validation error because the form still differs from the saved data' do
    visit edit_profile_path
    fill_in I18n.t('profiles.edit_view.name'), with: ''

    click_button I18n.t('profiles.edit_view.save')

    expect(page).to have_css('p.text-red-600', text: I18n.t('errors.messages.blank'))
    expect(page).to have_button(I18n.t('profiles.edit_view.save'), disabled: false)
  end

  it 'shows the inline error on the name field without leaving the phone form' do
    visit edit_profile_path
    fill_in I18n.t('profiles.edit_view.name'), with: ''

    click_button I18n.t('profiles.edit_view.save')

    expect(page).to have_css('input[name="user[name]"].border-red-300')
    expect(page).to have_css('p.text-red-600', text: I18n.t('errors.messages.blank'))
    expect(page).to fit_the_phone_width
  end

  it 'puts a 220px save button on the desktop topbar before a divider and the bell' do
    create(:notification, user: current_user)
    emulate_desktop_screen

    visit edit_profile_path

    topbar = find('header', text: I18n.t('profiles.edit_view.heading'))
    bell = topbar.find(:link, 'Notificações, 1 não lida')

    expect(topbar).to have_text(I18n.t('profiles.edit_view.desktop_subtitle'))
    expect(box(topbar.find(:button, I18n.t('profiles.edit_view.save'), disabled: true))['width'].round).to eq(220)
    expect(bell).to have_css('span.bg-red-500', text: '1')
    expect(bell.evaluate_script('this.previousElementSibling.className')).to eq('w-px h-6 bg-slate-200')
  end

  it 'saves the profile from the button on the desktop topbar outside the form' do
    emulate_desktop_screen
    visit edit_profile_path
    fill_in I18n.t('profiles.edit_view.name'), with: 'Joana Motorista'

    find('header', text: I18n.t('profiles.edit_view.heading')).click_button(I18n.t('profiles.edit_view.save'))

    expect(find('header', text: I18n.t('profiles.edit_view.heading'))).to have_css('button.bg-emerald-500', text: I18n.t('profiles.edit_view.saved'))
    expect(current_user.reload.name).to eq('Joana Motorista')
  end

  it 'turns the save button into the spinner while the profile is being submitted on a phone' do
    visit edit_profile_path
    page.execute_script("document.getElementById('profile-form').addEventListener('submit', (event) => event.preventDefault())")
    fill_in I18n.t('profiles.edit_view.name'), with: 'Joana Motorista'

    click_button I18n.t('profiles.edit_view.save')

    expect(page).to have_css('#profile-form button.bg-blue-600\/80', text: I18n.t('profiles.edit_view.saving'))
    expect(page).to have_css('#profile-form button .animate-spin')
    expect(page).to fit_the_phone_width
  end

  it 'brings the save button back from the spinner when the submission fails on a phone' do
    visit edit_profile_path
    page.execute_script("document.getElementById('profile-form').addEventListener('submit', (event) => event.preventDefault())")
    fill_in I18n.t('profiles.edit_view.name'), with: 'Joana Motorista'
    click_button I18n.t('profiles.edit_view.save')
    expect(page).to have_css('#profile-form button.bg-blue-600\/80', text: I18n.t('profiles.edit_view.saving'))

    page.execute_script(<<~JS)
      document.getElementById('profile-form').dispatchEvent(new CustomEvent('turbo:submit-end', { bubbles: true, detail: { success: false } }))
    JS

    expect(page).to have_css('#profile-form button.bg-blue-600', text: I18n.t('profiles.edit_view.save'))
    expect(page).to have_no_css('#profile-form button.bg-blue-600\/80')
    expect(page).to fit_the_phone_width
  end

  it 'shows Salvo! in emerald after saving and returns to the disabled button on a phone' do
    visit edit_profile_path
    fill_in I18n.t('profiles.edit_view.name'), with: 'Joana Motorista'

    click_button I18n.t('profiles.edit_view.save')

    expect(page).to have_css('#profile-form button.bg-emerald-500', text: I18n.t('profiles.edit_view.saved'))
    expect(page).to have_css('#profile-form button[data-save-state-target="idle"]:disabled', text: I18n.t('profiles.edit_view.save'))
    expect(current_user.reload.name).to eq('Joana Motorista')
    expect(page).to fit_the_phone_width
  end
end
