module MaintenancePalette
  MAINTENANCE_STATUS_STYLES = {
    overdue: { color: '#dc2626', badge_class: 'text-red-700 bg-red-100 border-red-200', tint_class: 'border-red-200 bg-red-50/60' },
    soon:    { color: '#f59e0b', badge_class: 'text-amber-700 bg-amber-100 border-amber-200', tint_class: 'border-amber-200 bg-amber-50/50' },
    ok:      { color: '#10b981', badge_class: 'text-slate-500 bg-slate-100 border-slate-200', tint_class: '' }
  }.freeze

  MAINTENANCE_ICONS = {
    'engine'     => PhlexIcons::Lucide::Wrench,
    'filters'    => PhlexIcons::Lucide::Wind,
    'tires'      => PhlexIcons::Lucide::Disc,
    'brakes'     => PhlexIcons::Lucide::Shield,
    'electrical' => PhlexIcons::Lucide::Zap,
    'other'      => PhlexIcons::Lucide::Settings
  }.freeze

  DEFAULT_ICON = PhlexIcons::Lucide::Settings

  def maintenance_icon(kind)
    MAINTENANCE_ICONS.fetch(kind, DEFAULT_ICON)
  end
end
