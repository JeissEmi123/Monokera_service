require "rails_helper"

RSpec.describe Application::Outbox::PublishPendingEvents do
  it "publishes pending events and marks them as published" do
    event = create(:outbox_event, status: "pending")

    publisher = instance_double(Infrastructure::Messaging::RabbitmqPublisher)
    expect(publisher).to receive(:publish).with(routing_key: event.routing_key, payload: event.payload)

    described_class.new(publisher: publisher).call(limit: 10)

    event.reload
    expect(event.status).to eq("published")
    expect(event.published_at).not_to be_nil
    expect(event.last_error).to be_nil
  end

  it "increments attempts and keeps pending on publish failure" do
    event = create(:outbox_event, status: "pending", attempts: 0)

    publisher = instance_double(Infrastructure::Messaging::RabbitmqPublisher)
    allow(publisher).to receive(:publish).and_raise(StandardError, "boom")

    described_class.new(publisher: publisher).call(limit: 10)

    event.reload
    expect(event.status).to eq("pending")
    expect(event.attempts).to eq(1)
    expect(event.last_error).to include("StandardError")
  end

  it "marks event as failed when max attempts is reached" do
    event = create(:outbox_event, status: "pending", attempts: described_class::MAX_ATTEMPTS - 1)

    publisher = instance_double(Infrastructure::Messaging::RabbitmqPublisher)
    allow(publisher).to receive(:publish).and_raise(StandardError, "boom")

    described_class.new(publisher: publisher).call(limit: 10)

    event.reload
    expect(event.status).to eq("failed")
    expect(event.attempts).to eq(described_class::MAX_ATTEMPTS)
  end
end

