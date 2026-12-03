require 'rails_helper'

RSpec.describe Profiles::AvatarActionsComponent, type: :component do
  context 'without a photo' do
    let(:actions) { Capybara.string(view_context.render(described_class.new(user: build(:user, name: 'Weslley')))) }

    it 'opens the file picker straight from the avatar with the initial and from the camera' do
      expect(actions).to have_css('label[for="avatar-input"][aria-label="Escolher foto"]', text: 'W')
      expect(actions).to have_css('label[for="avatar-input"][aria-label="Trocar foto"].w-8.h-8')
    end

    it 'keeps the 28px X hidden until a preview needs discarding' do
      expect(actions).to have_css('button[type="button"][hidden][aria-label="Remover foto"][data-action="avatar-draft#dismiss"].w-7.h-7', visible: :all)
    end

    it 'prepares the hidden 84px preview ringed in blue and the pending captions' do
      expect(actions).to have_css('img[hidden][data-avatar-draft-target="preview"].w-\[84px\].h-\[84px\].rounded-full.object-cover.ring-2.ring-blue-500.ring-offset-2', visible: :all)
      expect(actions).to have_css('p[hidden][data-avatar-draft-target="newCaption"].text-xs.font-medium.text-blue-600', text: 'Foto nova · salve para aplicar', visible: :all)
      expect(actions).to have_css('p[hidden][data-avatar-draft-target="removedCaption"].text-blue-600', text: 'Foto será removida ao salvar', visible: :all)
    end

    it 'has no separate initial because the saved avatar already is the initial' do
      expect(actions).to have_no_css('[data-avatar-draft-target="initial"]', visible: :all)
    end

    it 'keeps the photo error slot hidden while there is no error' do
      expect(actions).to have_css('p[hidden][data-avatar-draft-target="error"].text-red-600', visible: :all)
    end
  end

  context 'with a photo' do
    let(:user) { create(:user, name: 'Joana') }
    let(:actions) { Capybara.string(view_context.render(described_class.new(user: user))) }

    before { user.avatar.attach(io: file_fixture('avatar.png').open, filename: 'avatar.png', content_type: 'image/png') }

    it 'still opens the file picker straight from the avatar and the camera' do
      expect(actions).to have_css('label[for="avatar-input"][aria-label="Escolher foto"]')
      expect(actions).to have_css('label[for="avatar-input"][aria-label="Trocar foto"].w-8.h-8')
    end

    it 'shows the 28px X on the top-right corner as a plain button that posts nothing' do
      expect(actions).to have_css('button[type="button"][aria-label="Remover foto"].absolute.-top-1.-right-1.w-7.h-7')
      expect(actions).to have_no_css('form', visible: :all)
    end

    it 'keeps the initial hidden behind the saved photo for a pending removal' do
      expect(actions).to have_css('[data-avatar-draft-target="saved"] img.object-cover')
      expect(actions).to have_css('[hidden][data-avatar-draft-target="initial"]', text: 'J', visible: :all)
    end
  end

  context 'with a refused photo' do
    let(:user) { build(:user) }
    let(:actions) { Capybara.string(view_context.render(described_class.new(user: user))) }

    before { user.errors.add(:avatar, :content_type_invalid) }

    it 'shows the error under the avatar in the field error style' do
      expect(actions).to have_css('p[data-avatar-draft-target="error"].text-xs.text-red-600', text: 'Foto deve ser JPG, PNG ou WebP')
      expect(actions).to have_css('p[data-avatar-draft-target="error"] svg')
    end
  end
end
