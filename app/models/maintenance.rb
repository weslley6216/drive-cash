class Maintenance < ApplicationRecord
  belongs_to :vehicle

  self.ignored_columns += ['category']

  KINDS = %w[engine filters tires brakes electrical other].freeze
  MAX_NAME_LENGTH = 60

  enum :kind, KINDS.zip(KINDS).to_h, prefix: true, validate: true

  normalizes :name, with: ->(value) { value.squish }

  before_validation { self.name_key = self.class.name_key_for(name) }

  MAX_KM_AHEAD_OF_ODOMETER = 2_000

  validates :last_done_km, :interval_km, presence:     true,
                                         numericality: { greater_than: 0, only_integer: true }
  validates :last_done_km, numericality: { less_than_or_equal_to: :max_done_km }, if: -> { vehicle.present? }
  validates :estimated_cost, numericality: { greater_than_or_equal_to: 0, allow_blank: true }
  validates :name, presence: true, length: { maximum: MAX_NAME_LENGTH }
  validates :name_key, uniqueness: { scope: :vehicle_id }

  scope :named, ->(text) { where(name_key: name_key_for(text)) }

  def self.name_key_for(text)
    I18n.transliterate(text.to_s).downcase.squish
  end

  def progress
    (done.to_f / interval_km) * 100
  end

  def done
    vehicle.odometer_km - last_done_km
  end

  def target
    last_done_km + interval_km
  end

  def km_until
    target - vehicle.odometer_km
  end

  def max_done_km
    vehicle.odometer_km + MAX_KM_AHEAD_OF_ODOMETER
  end

  def companions
    vehicle.maintenances.where.not(id: id).order(:name)
  end
end
