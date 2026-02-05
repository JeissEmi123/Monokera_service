require "rails_helper"

RSpec.describe Application::Orders::CreateOrder do
  it "creates order + outbox_event in the same transaction" do
    customer_client = instance_double(Infrastructure::Customers::CustomerServiceClient)
    allow(customer_client).to receive(:fetch_customer).and_return(
      { "customer_name" => "Ana Gomez", "address" => "Calle 123, Bogota" }
    )

    allow(Interfaces::Jobs::Outbox::PublishPendingWorker).to receive(:perform_async)

    use_case = described_class.new(customer_client: customer_client, clock: -> { Time.utc(2026, 2, 5, 0, 0, 0) })

    expect do
      use_case.call(
        customer_id: 1,
        product_name: "Mouse",
        quantity: 2,
        price: "19.99",
        status: "created",
        currency: "COP",
        trace_id: "trace-1"
      )
    end.to change(Order, :count).by(1).and change(OutboxEvent, :count).by(1)
  end

  it "rolls back order if outbox insert fails" do
    customer_client = instance_double(Infrastructure::Customers::CustomerServiceClient)
    allow(customer_client).to receive(:fetch_customer).and_return(
      { "customer_name" => "Ana Gomez", "address" => "Calle 123, Bogota" }
    )

    allow(Interfaces::Jobs::Outbox::PublishPendingWorker).to receive(:perform_async)

    use_case = described_class.new(customer_client: customer_client)

    allow(OutboxEvent).to receive(:create!).and_raise(ActiveRecord::RecordInvalid.new(OutboxEvent.new))

    expect do
      use_case.call(
        customer_id: 1,
        product_name: "Mouse",
        quantity: 2,
        price: "19.99",
        status: "created",
        currency: "COP",
        trace_id: "trace-2"
      )
    end.to raise_error(ActiveRecord::RecordInvalid)

    expect(Order.count).to eq(0)
  end
end

