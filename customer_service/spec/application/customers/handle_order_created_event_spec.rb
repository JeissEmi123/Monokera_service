require "rails_helper"

RSpec.describe Application::Customers::HandleOrderCreatedEvent do
  def build_payload(event_id:, customer_id:)
    {
      event_id: event_id,
      event_type: "order.created.v1",
      occurred_at: Time.now.utc.iso8601,
      producer: "order_service",
      trace_id: "trace-1",
      data: {
        order_id: SecureRandom.uuid,
        customer_id: customer_id,
        product_name: "Mouse",
        quantity: 1,
        price_cents: 1000,
        currency: "COP",
        status: "created"
      }
    }.to_json
  end

  it "increments orders_count for a valid event and records it as processed" do
    create(:customer, id: 1, orders_count: 0)
    event_id = SecureRandom.uuid

    described_class.new.call(build_payload(event_id: event_id, customer_id: 1))

    expect(Customer.find(1).orders_count).to eq(1)
    expect(ProcessedEvent.find(event_id).event_type).to eq("order.created.v1")
  end

  it "is idempotent by event_id (duplicates do not increment)" do
    create(:customer, id: 1, orders_count: 0)
    event_id = SecureRandom.uuid
    payload = build_payload(event_id: event_id, customer_id: 1)

    described_class.new.call(payload)
    described_class.new.call(payload)

    expect(Customer.find(1).orders_count).to eq(1)
  end

  it "raises InvalidEvent for invalid JSON" do
    expect { described_class.new.call("not-json") }.to raise_error(Application::Errors::InvalidEvent)
  end
end

