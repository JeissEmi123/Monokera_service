require Rails.root.join("lib/json_log_formatter")

service_name = ENV.fetch("SERVICE_NAME", "customer_service")

$stdout.sync = true
$stderr.sync = true

formatter = JsonLogFormatter.new(service: service_name)

stdout_logger = ActiveSupport::Logger.new($stdout)
stdout_logger.formatter = formatter

broadcast_logger = ActiveSupport::BroadcastLogger.new(stdout_logger)

Rails.application.config.log_formatter = formatter
Rails.application.config.logger = broadcast_logger
Rails.application.config.log_tags = []

Rails.logger = broadcast_logger
ActiveSupport::LogSubscriber.logger = broadcast_logger
ActiveRecord::Base.logger = broadcast_logger if defined?(ActiveRecord::Base)
