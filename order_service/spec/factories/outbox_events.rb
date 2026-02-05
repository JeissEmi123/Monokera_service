FactoryBot.define do
  factory :outbox_event do
    id { SecureRandom.uuid }
    aggregate_type { "Order" }
    aggregate_id { SecureRandom.uuid }
    event_type { "order.created.v1" }
    routing_key { "order.created.v1" }
    payload do
      {
        event_id: id,
        event_type: event_type,
        occurred_at: Time.now.utc.iso8601,
        producer: "order_service",
        trace_id: "test-trace",
        data: {
          order_id: SecureRandom.uuid,
          customer_id: 1,
          product_name: "Mouse",
          quantity: 2,
          price_cents: 1999,
          currency: "COP",
          status: "created"
        }
      }
    end
    status { "pending" }
    attempts { 0 }
  end
end

