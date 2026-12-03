require 'rails_helper'

RSpec.describe Profiles::AvatarActionsComponent, type: :component do
  context 'without a photo' do
    let(:actions) { Capybara.string(view_context.render(described_class.new(user: build(:user, name: 'Weslley')))) }

    it 'opens the file picker straight from the avatar with the initial and from the camera' do
      expect(actions).to have_css('label[for="avatar-input"][aria-label="Escolher foto"]', text: 'W')
      expect(actions).to have_css('label[for="avatar-input"][aria-label="Trocar foto"].w-8.h-8')
    end

    it 'offers no remove button' do
      expect(actions).to have_no_css('button[aria-label="Remover foto"]', visible: :all)
    end
  end

  context 'with a photo' do
    let(:user) { create(:user) }
    let(:actions) { Capybara.string(view_context.render(described_class.new(user: user))) }

    before { user.avatar.attach(io: file_fixture('avatar.png').open, filename: 'avatar.png', content_type: 'image/png') }

    it 'still opens the file picker straight from the avatar and the camera' do
      expect(actions).to have_css('label[for="avatar-input"][aria-label="Escolher foto"]')
      expect(actions).to have_css('label[for="avatar-input"][aria-label="Trocar foto"].w-8.h-8')
    end

    it 'puts the 28px remove X on the top-right corner posting a delete' do
      form = actions.find('form.absolute.-top-1.-right-1[action="/profile/avatar"]')

      expect(form).to have_css('input[name="_method"][value="delete"]', visible: :all)
      expect(form).to have_css('button[aria-label="Remover foto"].w-7.h-7')
    end
  end
end
