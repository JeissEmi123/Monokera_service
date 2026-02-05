require "securerandom"
require "time"

module Application
  module Orders
    class CreateOrder
      EVENT_TYPE = "order.created.v1"
      PRODUCER = "order_service"

      def initialize(customer_client: Infrastructure::Customers::CustomerServiceClient.new, clock: -> { Time.current })
        @customer_client = customer_client
        @clock = clock
      end

      def call(customer_id:, product_name:, quantity:, price:, status:, currency: nil, trace_id: Current.trace_id)
        currency = currency.presence || "COP"
        customer_id = Integer(customer_id)
        quantity = Integer(quantity)

        customer = fetch_customer(customer_id: customer_id, trace_id: trace_id)
        price_cents = Domain::Money.cents_from_decimal(price)

        occurred_at = @clock.call.utc
        event_id = SecureRandom.uuid

        order = nil
        ActiveRecord::Base.transaction do
          order = Order.create!(
            customer_id: customer_id,
            product_name: product_name,
            quantity: quantity,
            price_cents: price_cents,
            currency: currency,
            status: status,
            customer_snapshot: {
              customer_name: customer.fetch("customer_name"),
              address: customer.fetch("address")
            }
          )

          OutboxEvent.create!(
            id: event_id,
            aggregate_type: "Order",
            aggregate_id: order.id,
            event_type: EVENT_TYPE,
            routing_key: routing_key,
            payload: build_event_payload(event_id: event_id, occurred_at: occurred_at, trace_id: trace_id, order: order),
            status: :pending
          )
        end

        Interfaces::Jobs::Outbox::PublishPendingWorker.perform_async

        StructuredLogger.info(
          message: "order_created",
          order_id: order.id,
          customer_id: order.customer_id,
          event_id: event_id,
          event_type: EVENT_TYPE
        )

        order
      rescue Infrastructure::Customers::CustomerServiceClient::NotFound
        raise Application::Errors::CustomerNotFound, "customer_id=#{customer_id} not found"
      rescue Infrastructure::Customers::CustomerServiceClient::Unavailable => e
        raise Application::Errors::DependencyUnavailable, e.message
      rescue Domain::Money::InvalidAmount, ArgumentError => e
        raise Application::Errors::InvalidRequest, e.message
      end

      private

      def routing_key
        ENV.fetch("RABBITMQ_ROUTING_KEY_ORDER_CREATED", EVENT_TYPE)
      end

      def fetch_customer(customer_id:, trace_id:)
        @customer_client.fetch_customer(customer_id: customer_id, trace_id: trace_id)
      end

      def build_event_payload(event_id:, occurred_at:, trace_id:, order:)
        {
          event_id: event_id,
          event_type: EVENT_TYPE,
          occurred_at: occurred_at.iso8601,
          producer: PRODUCER,
          trace_id: trace_id,
          data: {
            order_id: order.id,
            customer_id: order.customer_id,
            product_name: order.product_name,
            quantity: order.quantity,
            price_cents: order.price_cents,
            currency: order.currency,
            status: order.status
          }
        }
      end
    end
  end
end

