class CajuUsage < ApplicationRecord
  MONTHLY_LIMIT = 10

  belongs_to :user

  validates :month, presence: true, uniqueness: { scope: :user_id }
  validates :messages_count, numericality: {
    only_integer:             true,
    greater_than_or_equal_to: 0,
    less_than_or_equal_to:    MONTHLY_LIMIT
  }
end
