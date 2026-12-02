require 'rails_helper'

RSpec.describe MaintenancePalette do
  let(:palette) { Class.new { include MaintenancePalette }.new }

  it 'maps each maintenance kind to the prototype icon' do
    expect(palette.maintenance_icon('engine')).to eq(PhlexIcons::Lucide::Wrench)
    expect(palette.maintenance_icon('filters')).to eq(PhlexIcons::Lucide::Wind)
    expect(palette.maintenance_icon('tires')).to eq(PhlexIcons::Lucide::Disc)
    expect(palette.maintenance_icon('brakes')).to eq(PhlexIcons::Lucide::Shield)
    expect(palette.maintenance_icon('electrical')).to eq(PhlexIcons::Lucide::Zap)
    expect(palette.maintenance_icon('other')).to eq(PhlexIcons::Lucide::Settings)
  end

  it 'falls back to Settings for an unknown kind' do
    expect(palette.maintenance_icon('gearbox')).to eq(PhlexIcons::Lucide::Settings)
  end
end
