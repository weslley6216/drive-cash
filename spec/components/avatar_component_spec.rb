require 'rails_helper'

RSpec.describe AvatarComponent, type: :component do
  it 'renders the uppercased first letter of the name inside a blue circle with the given size' do
    html = view_context.render(described_class.new(user: build(:user, name: 'weslley campos'), size_classes: 'w-14 h-14 text-xl font-bold'))

    expect(html).to include('w-14 h-14 text-xl font-bold rounded-full bg-blue-600')
    expect(html).to match(/>\s*W\s*</)
  end

  it 'falls back to a question mark when the name is blank' do
    html = view_context.render(described_class.new(user: build(:user, name: '   '), size_classes: 'w-16 h-16'))

    expect(html).to match(/>\s*\?\s*</)
  end

  it 'shows the attached photo cropped into the circle instead of the initial' do
    user = create(:user, name: 'Weslley')
    user.avatar.attach(io: file_fixture('avatar.png').open, filename: 'avatar.png', content_type: 'image/png')

    html = view_context.render(described_class.new(user: user, size_classes: 'w-14 h-14 text-xl font-bold'))

    expect(html).to include('w-14 h-14 text-xl font-bold rounded-full object-cover')
    expect(html).to include('/rails/active_storage/blobs/redirect/')
    expect(html).not_to match(/>\s*W\s*</)
  end
end
