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

  it 'uploads the chosen photo resized to a JPEG right after it is picked and shows it in the avatar' do
    visit edit_profile_path

    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true

    expect(page).to have_css("img.object-cover[src*='/rails/active_storage/blobs/redirect/']")
    expect(current_user.reload.avatar.blob.content_type).to eq('image/jpeg')
    expect(page).to fit_the_phone_width
  end

  it 'flattens a translucent photo on white instead of black when it is resized to JPEG' do
    visit edit_profile_path

    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('spec/fixtures/files/avatar.png'), make_visible: true
    photo = find("img.object-cover[src*='/rails/active_storage/blobs/redirect/']")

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

  it 'refuses a file that is not a photo with the Portuguese message and keeps the initial' do
    visit edit_profile_path

    attach_file I18n.t('profiles.edit_view.change_photo'), Rails.root.join('Gemfile'), make_visible: true

    expect(page).to have_text('Foto deve ser JPG, PNG ou WebP')
    expect(page).to have_no_css('img.object-cover')
    expect(current_user.reload.avatar).not_to be_attached
  end

  context 'with a photo' do
    let(:current_user) { create(:user, name: 'Joana Motorista') }

    before { current_user.avatar.attach(io: file_fixture('avatar.png').open, filename: 'avatar.png', content_type: 'image/png') }

    it 'opens the photo sheet with change, remove in red and cancel on a phone' do
      visit edit_profile_path

      click_button I18n.t('profiles.edit_view.photo_actions')

      sheet = find('[role="dialog"]', text: I18n.t('profiles.edit_view.photo_actions_title'))
      expect(sheet).to have_css("label[for='avatar-input']", text: I18n.t('profiles.edit_view.change_photo'))
      expect(sheet).to have_css('button.text-red-600', text: I18n.t('profiles.edit_view.remove_photo'))
      expect(sheet).to have_button(I18n.t('profiles.edit_view.cancel'))
      expect((box(sheet)['y'] + box(sheet)['height']).round).to eq(844)
      expect(page).to fit_the_phone_width
    end

    it 'opens the photo actions from the camera button too' do
      visit edit_profile_path

      click_button I18n.t('profiles.edit_view.change_photo')

      expect(page).to have_css('[role="dialog"]', text: I18n.t('profiles.edit_view.photo_actions_title'))
    end

    it 'closes the photo sheet on Cancelar without removing the photo' do
      visit edit_profile_path
      click_button I18n.t('profiles.edit_view.photo_actions')

      click_button I18n.t('profiles.edit_view.cancel')

      expect(page).to have_no_css('[role="dialog"]', text: I18n.t('profiles.edit_view.photo_actions_title'))
      expect(current_user.reload.avatar).to be_attached
    end

    it 'removes the photo without confirmation and shows Foto removida centered under the header on a phone' do
      visit edit_profile_path
      expect(page).to have_css("img.object-cover[src*='/rails/active_storage/blobs/redirect/']")
      click_button I18n.t('profiles.edit_view.photo_actions')

      click_button I18n.t('profiles.edit_view.remove_photo')

      pill = find('[role="status"] div', text: I18n.t('profiles.avatars.destroy.removed'))
      expect(page).to have_css("label[aria-label='#{I18n.t('profiles.edit_view.choose_photo')}']", text: 'J')
      expect((box(pill)['x'] + (box(pill)['width'] / 2)).round).to eq(195)
      expect(box(pill)['y'].round).to eq(132)
      expect(current_user.reload.avatar).not_to be_attached
      expect(page).to fit_the_phone_width
    end

    it 'anchors the 208px photo popover under the avatar on the desktop' do
      emulate_desktop_screen
      visit edit_profile_path

      click_button I18n.t('profiles.edit_view.photo_actions')

      popover = find('[role="menu"]')
      avatar = box(find_button(I18n.t('profiles.edit_view.photo_actions')))
      expect(box(popover)['width'].round).to eq(208)
      expect((box(popover)['x'] + 104 - avatar['x'] - (avatar['width'] / 2)).round).to eq(0)
      expect(box(popover)['y']).to be > (avatar['y'] + avatar['height'])
      expect(popover).to have_css('button.text-red-600', text: I18n.t('profiles.edit_view.remove_photo'))
      expect(page).to have_no_css('[role="dialog"]', text: I18n.t('profiles.edit_view.photo_actions_title'))
    end

    it 'closes the photo popover on a click outside it on the desktop' do
      emulate_desktop_screen
      visit edit_profile_path
      click_button I18n.t('profiles.edit_view.photo_actions')
      expect(page).to have_css('[role="menu"]')

      find('header', text: I18n.t('profiles.edit_view.heading')).click

      expect(page).to have_no_css('[role="menu"]')
    end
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
    expect(box(topbar.find(:button, I18n.t('profiles.edit_view.save')))['width'].round).to eq(220)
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

    click_button I18n.t('profiles.edit_view.save')

    expect(page).to have_css('#profile-form button.bg-blue-600\/80', text: I18n.t('profiles.edit_view.saving'))
    expect(page).to have_css('#profile-form button .animate-spin')
    expect(page).to fit_the_phone_width
  end

  it 'brings the save button back from the spinner when the submission fails on a phone' do
    visit edit_profile_path
    page.execute_script("document.getElementById('profile-form').addEventListener('submit', (event) => event.preventDefault())")
    click_button I18n.t('profiles.edit_view.save')
    expect(page).to have_css('#profile-form button.bg-blue-600\/80', text: I18n.t('profiles.edit_view.saving'))

    page.execute_script(<<~JS)
      document.getElementById('profile-form').dispatchEvent(new CustomEvent('turbo:submit-end', { bubbles: true, detail: { success: false } }))
    JS

    expect(page).to have_css('#profile-form button.bg-blue-600', text: I18n.t('profiles.edit_view.save'))
    expect(page).to have_no_css('#profile-form button.bg-blue-600\/80')
    expect(page).to fit_the_phone_width
  end

  it 'shows Salvo! in emerald after saving and returns to the idle button on a phone' do
    visit edit_profile_path
    fill_in I18n.t('profiles.edit_view.name'), with: 'Joana Motorista'

    click_button I18n.t('profiles.edit_view.save')

    expect(page).to have_css('#profile-form button.bg-emerald-500', text: I18n.t('profiles.edit_view.saved'))
    expect(page).to have_css('#profile-form button.bg-blue-600', text: I18n.t('profiles.edit_view.save'))
    expect(current_user.reload.name).to eq('Joana Motorista')
    expect(page).to fit_the_phone_width
  end
end
