require 'rails_helper'

RSpec.describe Profiles::AvatarCropComponent, type: :component do
  let(:crop) { Capybara.string(view_context.render(described_class.new)) }

  it 'starts hidden until a photo is chosen' do
    expect(crop).to have_css('[data-avatar-crop-target="overlay"].hidden', visible: :all)
  end

  it 'frames the photo full screen in slate-950 on the phone and in a 400px white modal on the desktop' do
    dialog = crop.find('[role="dialog"]', visible: :all)

    expect(dialog[:class]).to include('bg-slate-950')
    expect(dialog[:class]).to include('lg:w-[400px]')
    expect(dialog).to have_css('p.lg\:hidden', text: 'Arraste e use dois dedos para ajustar', visible: :all)
    expect(dialog).to have_css('p.hidden.lg\:block', text: 'Arraste para posicionar e use o zoom para ajustar', visible: :all)
    expect(dialog).to have_css('button.hidden.lg\:flex[aria-label="Fechar"]', visible: :all)
  end

  it 'masks a 78% circle over the draggable photo' do
    expect(crop).to have_css('[data-avatar-crop-target="area"].touch-none', visible: :all)
    expect(crop).to have_css('[data-avatar-crop-target="mask"].w-\[78\%\].rounded-full.border-white\/90', visible: :all)
  end

  it 'zooms from 0 to 100 with the slider and the 44px minus and plus buttons' do
    expect(crop).to have_css('input[type="range"][min="0"][max="100"][aria-label="Zoom"]', visible: :all)
    expect(crop).to have_css('button.w-11.h-11[aria-label="Diminuir zoom"]', visible: :all)
    expect(crop).to have_css('button.w-11.h-11[aria-label="Aumentar zoom"]', visible: :all)
  end

  it 'offers Cancelar and a plain Usar foto button that only closes the framing' do
    expect(crop).to have_css('button', text: 'Cancelar', visible: :all)
    expect(crop).to have_css('button[type="button"][data-action="avatar-crop#confirm"].bg-blue-600', exact_text: 'Usar foto', visible: :all)
    expect(crop).to have_no_css('.animate-spin', visible: :all)
  end
end
