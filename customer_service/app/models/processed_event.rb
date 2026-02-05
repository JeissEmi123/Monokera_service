class ProcessedEvent < ApplicationRecord
  self.primary_key = :event_id

  validates :event_id, presence: true
  validates :event_type, :processed_at, presence: true
end
