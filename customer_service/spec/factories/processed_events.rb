FactoryBot.define do
  factory :processed_event do
    event_id { SecureRandom.uuid }
    event_type { "order.created.v1" }
    processed_at { Time.current }
    payload_hash { Digest::SHA256.hexdigest("payload") }
  end
end

