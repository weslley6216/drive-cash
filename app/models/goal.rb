class Goal < ApplicationRecord
  KINDS = %w[weekly monthly annual].freeze
  METRICS = %w[profit earnings].freeze
  NEAR_MISS_PERCENT = 80
  PERIOD_BUILDERS = {
    'weekly'  => ->(date) { [date.beginning_of_week, date.end_of_week] },
    'monthly' => ->(date) { [date.beginning_of_month, date.end_of_month] },
    'annual'  => ->(date) { [Date.new(date.year, 1, 1), Date.new(date.year, 12, 31)] }
  }.freeze

  belongs_to :user

  enum :kind, KINDS.zip(KINDS).to_h, prefix: true
  enum :metric, METRICS.zip(METRICS).to_h, prefix: true

  validates :target_amount, presence: true, numericality: { greater_than: 0, allow_blank: true }
  validates :period_start, :period_end, presence: true
  validates :kind, uniqueness: { scope: [:user_id, :period_start] }
  validate :period_consistency

  scope :active_at, ->(date) { where('period_start <= ? AND period_end >= ?', date, date) }
  scope :for_kind, ->(kind) { where(kind: kind) }

  def self.new_form_defaults
    today = Date.current
    {
      kind:         'monthly',
      metric:       'profit',
      period_start: today.beginning_of_month,
      period_end:   today.end_of_month
    }
  end

  def self.period_for(kind, date)
    start_date, end_date = PERIOD_BUILDERS.fetch(kind).call(date)
    start_date..end_date
  end

  def ended?
    period_end < Date.current
  end

  def reached_by?(amount)
    amount >= target_amount
  end

  def locked_by?(amount)
    ended? || reached_by?(amount)
  end

  def next_period
    Goal.period_for(kind, period_end + 1)
  end

  def celebrate!
    return false if celebrated_at.present?

    update!(celebrated_at: Time.current)
    true
  end

  private

  def period_consistency
    return if period_start.blank? || period_end.blank?

    errors.add(:period_end, :after_start) if period_end <= period_start
  end
end
