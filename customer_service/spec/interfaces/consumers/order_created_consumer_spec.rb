require "rails_helper"

RSpec.describe Interfaces::Consumers::OrderCreatedConsumer do
  it "rejects invalid events (no requeue) so they go to the DLQ" do
    handler = instance_double(Application::Customers::HandleOrderCreatedEvent)
    allow(handler).to receive(:call).and_raise(Application::Errors::InvalidEvent, "bad payload")

    consumer = described_class.new(
      amqp_url: "amqp://example.invalid",
      exchange_name: "orders.topic",
      routing_key: "order.created.v1",
      queue_name: "customer_service.order_created",
      dlx_name: "customer_service.dlx",
      dlq_name: "customer_service.order_created.dlq",
      handler: handler
    )

    channel = instance_double("BunnyChannel")
    delivery_info = instance_double("DeliveryInfo", delivery_tag: "tag-1")

    expect(channel).to receive(:reject).with("tag-1", false)

    consumer.send(:handle_delivery, channel: channel, delivery_info: delivery_info, body: "invalid")
  end
end

