class OutboxEvent < ApplicationRecord
  enum :status, { pending: "pending", published: "published", failed: "failed" }, default: :pending

  validates :aggregate_type, :aggregate_id, :event_type, :routing_key, :payload, presence: true
  validates :attempts, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
end

