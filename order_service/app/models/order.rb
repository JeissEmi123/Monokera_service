class Order < ApplicationRecord
  STATUSES = %w[created confirmed cancelled].freeze

  validates :customer_id, numericality: { only_integer: true, greater_than: 0 }
  validates :product_name, presence: true
  validates :quantity, numericality: { only_integer: true, greater_than: 0 }
  validates :price_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :currency, presence: true
  validates :status, inclusion: { in: STATUSES }
end

