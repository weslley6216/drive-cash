require 'rails_helper'

RSpec.describe SidebarNavComponent, type: :component do
  let(:html) { view_context.render(described_class.new(active: active)) }
  let(:user) { build(:user, name: 'Weslley Campos') }

  before { allow(Current).to receive(:user).and_return(user) }

  context 'when active: :home' do
    let(:active) { :home }

    it 'renders 5 navigation tabs' do
      expect(html.scan('sidebar-tab').size).to eq(5)
    end

    it 'renders all tab labels from i18n' do
      %w[home analysis goals history vehicle].each do |tab|
        expect(html).to include(I18n.t("sidebar_nav_component.tabs.#{tab}"))
      end
    end

    it 'highlights the active tab with blue styling' do
      expect(html).to include('bg-blue-50')
      expect(html).to include('text-blue-700')
    end

    it 'dims inactive tabs with slate styling' do
      expect(html.scan('text-slate-600').size).to be >= 5
    end

    it 'is hidden on mobile and visible on desktop' do
      expect(html).to include('hidden')
      expect(html).to include('lg:flex')
    end

    it 'renders BrandMarkComponent in the brand section' do
      expect(html).to include('w-9 h-9 rounded-lg')
      expect(html).to include('viewBox="0 0 100 100"')
      expect(html).not_to include('>DC<')
    end

    it 'renders the brand title and subtitle from i18n' do
      expect(html).to include(I18n.t('sidebar_nav_component.brand'))
      expect(html).to include(I18n.t('sidebar_nav_component.brand_subtitle'))
    end

    it 'renders the account footer with the first name and the account hint' do
      expect(html).to include('Weslley')
      expect(html).to include(I18n.t('sidebar_nav_component.account_hint'))
      expect(html).to include('href="/account"')
    end

    it 'links each tab to its route' do
      expect(html).to include('href="/"')
      expect(html).to include('href="/analysis"')
      expect(html).to include('href="/goals"')
      expect(html).to include('href="/history"')
      expect(html).to include('href="/vehicle"')
    end

    it 'marks the nav as turbo-permanent with a stable id' do
      expect(html).to include('id="sidebar-nav"')
      expect(html).to include('data-turbo-permanent')
    end

    it 'wires nav-active controller to the sidebar meta with an id on each tab and on the account footer' do
      expect(html).to include('data-controller="nav-active"')
      expect(html).to include('data-nav-active-key-value="sidebar"')
      expect(html.scan('data-nav-active-target="tab"').size).to eq(6)
      %w[home analysis goals history vehicle more].each do |id|
        expect(html).to include("data-nav-id=\"#{id}\"")
      end
      expect(html).to include('data-active-classes="bg-blue-50 text-blue-700"')
      expect(html).to include('data-inactive-classes="text-slate-600 hover:bg-slate-50"')
    end

    it 'lets the controller light the account footer with the prototype classes' do
      expect(html).to include('data-active-classes="bg-blue-50" data-inactive-classes="hover:bg-slate-50"')
      expect(html.scan('data-nav-active-target="part"').size).to eq(3)
      expect(html).to include('data-active-classes="text-blue-700" data-inactive-classes="text-slate-800"')
      expect(html).to include('data-active-classes="text-blue-600/80" data-inactive-classes="text-slate-500"')
      expect(html).to include('data-active-classes="text-blue-400" data-inactive-classes="text-slate-400"')
    end

    it 'sizes the tab icons at 18px so they inherit the tab color' do
      expect(html.scan('w-[18px] h-[18px]').size).to eq(5)
    end
  end

  it 'highlights the account footer when active: :more' do
    html = view_context.render(described_class.new(active: :more))

    expect(html).to include('rounded-lg bg-blue-50')
    expect(html).to include('text-blue-700')
  end

  it 'highlights only the analysis tab when active: :analysis' do
    html = view_context.render(described_class.new(active: :analysis))

    expect(html.scan('bg-blue-50').size).to eq(7)
  end

  context 'when the account has a photo' do
    let(:user) { create(:user, name: 'Weslley Campos') }

    it 'shows the account photo in the footer' do
      user.avatar.attach(io: file_fixture('avatar.png').open, filename: 'avatar.png', content_type: 'image/png')

      html = view_context.render(described_class.new(active: :home))

      expect(html).to include('w-8 h-8 text-xs font-semibold rounded-full object-cover')
    end
  end
end
