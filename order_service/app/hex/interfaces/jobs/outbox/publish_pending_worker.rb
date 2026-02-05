module Interfaces
  module Jobs
    module Outbox
      class PublishPendingWorker
        include Sidekiq::Worker

        sidekiq_options queue: :default, retry: 5

        def perform
          Current.trace_id = "sidekiq-#{jid}"
          Application::Outbox::PublishPendingEvents.new.call
        ensure
          Current.reset
        end
      end
    end
  end
end
