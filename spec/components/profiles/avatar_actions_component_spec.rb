require 'rails_helper'

RSpec.describe Profiles::AvatarActionsComponent, type: :component do
  context 'without a photo' do
    let(:actions) { Capybara.string(view_context.render(described_class.new(user: build(:user, name: 'Weslley')))) }

    it 'opens the file picker straight from the avatar with the initial and from the camera' do
      expect(actions).to have_css('label[for="avatar-input"][aria-label="Escolher foto"]', text: 'W')
      expect(actions).to have_css('label[for="avatar-input"][aria-label="Trocar foto"].w-8.h-8')
    end

    it 'offers no photo actions' do
      expect(actions).to have_no_css('button[aria-label="Ações da foto"]', visible: :all)
      expect(actions).to have_no_text(:all, 'Remover foto')
    end
  end

  context 'with a photo' do
    let(:user) { create(:user) }
    let(:actions) { Capybara.string(view_context.render(described_class.new(user: user))) }

    before { user.avatar.attach(io: file_fixture('avatar.png').open, filename: 'avatar.png', content_type: 'image/png') }

    it 'opens the photo actions from the avatar and the camera instead of the picker' do
      expect(actions).to have_css('button[type="button"][aria-label="Ações da foto"]')
      expect(actions).to have_css('button[type="button"][aria-label="Trocar foto"].w-8.h-8')
      expect(actions).to have_no_css('[aria-label="Escolher foto"]', visible: :all)
    end

    it 'lists change and remove in red in the phone sheet with a cancel button' do
      sheet = actions.find('[role="dialog"]', text: 'Foto de perfil', visible: :all)

      expect(sheet).to have_css('label[for="avatar-input"]', text: 'Trocar foto', visible: :all)
      expect(sheet).to have_css('form[action="/profile/avatar"] input[name="_method"][value="delete"]', visible: :all)
      expect(sheet).to have_css('button.text-red-600', text: 'Remover foto', visible: :all)
      expect(sheet).to have_css('button', text: 'Cancelar', visible: :all)
    end

    it 'lists change and remove in red in the 208px desktop popover' do
      popover = actions.find('[role="menu"].w-52', visible: :all)

      expect(popover).to have_css('label[for="avatar-input"]', text: 'Trocar foto', visible: :all)
      expect(popover).to have_css('button.text-red-600', text: 'Remover foto', visible: :all)
    end
  end
end
