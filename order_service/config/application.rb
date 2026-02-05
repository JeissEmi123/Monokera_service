require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_mailbox/engine"
require "action_text/engine"
require "action_view/railtie"
require "action_cable/engine"

Bundler.require(*Rails.groups)

module MonokeraOrderService
  class Application < Rails::Application
    config.load_defaults 8.1
    config.autoload_lib(ignore: %w[assets tasks])
    config.api_only = true

    config.active_storage.variant_processor = :disabled

    config.autoload_paths << Rails.root.join("app/hex")
    config.eager_load_paths << Rails.root.join("app/hex")

    config.active_job.queue_adapter = :sidekiq
  end
end
