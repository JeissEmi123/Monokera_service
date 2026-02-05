module Application
  module Outbox
    class PublishPendingEvents
      DEFAULT_LIMIT = 50
      MAX_ATTEMPTS = 10

      def initialize(publisher: Infrastructure::Messaging::RabbitmqPublisher.new)
        @publisher = publisher
      end

      def call(limit: DEFAULT_LIMIT)
        OutboxEvent.pending.order(created_at: :asc).limit(limit).each do |event|
          publish_one(event)
        end
      end

      private

      def publish_one(event)
        OutboxEvent.transaction do
          event.lock!
          return unless event.pending?

          @publisher.publish(routing_key: event.routing_key, payload: event.payload)

          event.update!(status: :published, published_at: Time.current, last_error: nil)
        end

        StructuredLogger.info(
          message: "outbox_event_published",
          event_id: event.id,
          event_type: event.event_type,
          routing_key: event.routing_key,
          aggregate_type: event.aggregate_type,
          aggregate_id: event.aggregate_id
        )
      rescue StandardError => e
        attempts = event.attempts + 1
        new_status = attempts >= MAX_ATTEMPTS ? :failed : :pending

        event.update!(
          attempts: attempts,
          status: new_status,
          last_error: "#{e.class}: #{e.message}"
        )

        StructuredLogger.error(
          message: "outbox_event_publish_failed",
          event_id: event.id,
          event_type: event.event_type,
          routing_key: event.routing_key,
          attempts: attempts,
          status: new_status,
          error: e.class.name,
          error_message: e.message
        )
      end
    end
  end
end

