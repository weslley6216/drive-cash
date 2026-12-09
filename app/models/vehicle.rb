class Vehicle < ApplicationRecord
  belongs_to :user
  has_many :maintenances, dependent: :destroy
  has_many :refuelings, dependent: :destroy

  validates :brand, :vehicle_model, :year, presence: true
  validates :odometer_km, presence: true, numericality: { greater_than_or_equal_to: 0, only_integer: true }
  validates :year, numericality: {
    only_integer:             true,
    greater_than_or_equal_to: 1900,
    less_than_or_equal_to:    ->(_record) { Date.current.year + 1 }
  }

  before_save :stamp_odometer_freshness

  ODOMETER_FRESH_DAYS = 7

  def updated_days_ago
    return nil if odometer_updated_at.nil?

    (Date.current - odometer_updated_at.to_date).to_i
  end

  def odometer_stale?
    updated_days_ago.nil? || updated_days_ago > ODOMETER_FRESH_DAYS
  end

  def tank_anchor_date
    refuelings.minimum(:date)
  end

  def odometer_km=(value)
    super
    odometer_km_will_change!
  end

  private

  def stamp_odometer_freshness
    return unless odometer_km_changed?
    return if odometer_updated_at_changed?

    self.odometer_updated_at = Time.current
  end
end
