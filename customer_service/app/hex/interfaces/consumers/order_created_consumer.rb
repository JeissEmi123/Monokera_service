require "bunny"

module Interfaces
  module Consumers
    class OrderCreatedConsumer
      def initialize(
        amqp_url: ENV.fetch("RABBITMQ_URL"),
        exchange_name: ENV.fetch("RABBITMQ_EXCHANGE", "orders.topic"),
        routing_key: ENV.fetch("RABBITMQ_ROUTING_KEY_ORDER_CREATED", "order.created.v1"),
        queue_name: ENV.fetch("RABBITMQ_QUEUE_ORDER_CREATED", "customer_service.order_created"),
        dlx_name: ENV.fetch("RABBITMQ_DLX", "customer_service.dlx"),
        dlq_name: ENV.fetch("RABBITMQ_DLQ_ORDER_CREATED", "customer_service.order_created.dlq"),
        handler: Application::Customers::HandleOrderCreatedEvent.new
      )
        @amqp_url = amqp_url
        @exchange_name = exchange_name
        @routing_key = routing_key
        @queue_name = queue_name
        @dlx_name = dlx_name
        @dlq_name = dlq_name
        @handler = handler
      end

      def start
        conn = Bunny.new(@amqp_url, automatically_recover: true)
        conn.start

        ch = conn.create_channel
        ch.prefetch(10)

        exchange = ch.topic(@exchange_name, durable: true)

        dlx = ch.direct(@dlx_name, durable: true)
        dlq = ch.queue(@dlq_name, durable: true)
        dlq.bind(dlx, routing_key: @dlq_name)

        queue_args = {
          "x-dead-letter-exchange" => @dlx_name,
          "x-dead-letter-routing-key" => @dlq_name
        }

        queue = ch.queue(@queue_name, durable: true, arguments: queue_args)
        queue.bind(exchange, routing_key: @routing_key)

        StructuredLogger.info(
          message: "consumer_listening",
          exchange: @exchange_name,
          routing_key: @routing_key,
          queue: @queue_name,
          dlq: @dlq_name
        )

        queue.subscribe(manual_ack: true, block: true) do |delivery_info, _properties, body|
          handle_delivery(channel: ch, delivery_info: delivery_info, body: body)
        end
      ensure
        conn&.close
      end

      private

      def handle_delivery(channel:, delivery_info:, body:)
        @handler.call(body)
        channel.ack(delivery_info.delivery_tag)
      rescue Application::Errors::InvalidEvent => e
        StructuredLogger.warn(
          message: "invalid_event_rejected",
          error_message: e.message
        )
        channel.reject(delivery_info.delivery_tag, false)
      rescue StandardError => e
        StructuredLogger.error(
          message: "consumer_processing_failed",
          error: e.class.name,
          error_message: e.message
        )
        channel.reject(delivery_info.delivery_tag, false)
      end
    end
  end
end

