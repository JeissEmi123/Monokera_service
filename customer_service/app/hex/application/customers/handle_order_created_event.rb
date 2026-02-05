require "digest"
require "json"

module Application
  module Customers
    class HandleOrderCreatedEvent
      EVENT_TYPE = "order.created.v1"

      def call(body)
        event = JSON.parse(body)

        event_type = event.fetch("event_type")
        return unless event_type == EVENT_TYPE

        event_id = event.fetch("event_id")
        trace_id = event["trace_id"]
        Current.trace_id = trace_id if trace_id.present?

        data = event.fetch("data")
        customer_id = Integer(data.fetch("customer_id"))

        payload_hash = Digest::SHA256.hexdigest(body)

        ActiveRecord::Base.transaction do
          ProcessedEvent.create!(
            event_id: event_id,
            event_type: event_type,
            processed_at: Time.current,
            payload_hash: payload_hash
          )

          updated = Customer.where(id: customer_id).update_all("orders_count = orders_count + 1")
          StructuredLogger.warn(message: "customer_not_found_for_event", customer_id: customer_id, event_id: event_id) if updated == 0
        end

        StructuredLogger.info(message: "order_created_event_processed", customer_id: customer_id, event_id: event_id)
      rescue ActiveRecord::RecordNotUnique
        StructuredLogger.info(message: "duplicate_event_ignored", event_id: event_id)
      rescue JSON::ParserError, KeyError, TypeError, ArgumentError => e
        raise Application::Errors::InvalidEvent, e.message
      ensure
        Current.reset
      end
    end
  end
end
