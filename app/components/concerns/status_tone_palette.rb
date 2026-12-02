module StatusTonePalette
  TONES = {
    earning:  'text-emerald-700 bg-emerald-50 border-emerald-200',
    paid:     'text-emerald-700 bg-emerald-50 border-emerald-200',
    received: 'text-emerald-700 bg-emerald-50 border-emerald-200',
    pending:  'text-amber-700 bg-amber-100 border-amber-200'
  }.freeze

  def status_tone(status_key) = TONES.fetch(status_key)
end
