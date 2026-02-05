require "bunny"
require "json"

module Infrastructure
  module Messaging
    class RabbitmqPublisher
      def initialize(
        amqp_url: ENV.fetch("RABBITMQ_URL"),
        exchange_name: ENV.fetch("RABBITMQ_EXCHANGE", "orders.topic")
      )
        @amqp_url = amqp_url
        @exchange_name = exchange_name
      end

      def publish(routing_key:, payload:)
        with_channel do |ch|
          exchange = ch.topic(@exchange_name, durable: true)
          exchange.publish(
            payload.to_json,
            routing_key: routing_key,
            persistent: true,
            content_type: "application/json"
          )
        end
      end

      private

      def with_channel
        conn = Bunny.new(@amqp_url, automatically_recover: true)
        conn.start
        ch = conn.create_channel
        yield ch
      ensure
        conn&.close
      end
    end
  end
end

