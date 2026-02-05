require "json"
require "time"

module StructuredLogger
  module_function

  def info(message:, **fields)
    log(:info, message:, **fields)
  end

  def warn(message:, **fields)
    log(:warn, message:, **fields)
  end

  def error(message:, **fields)
    log(:error, message:, **fields)
  end

  def log(level, message:, **fields)
    payload = {
      service: ENV.fetch("SERVICE_NAME", "customer_service"),
      trace_id: Current.trace_id,
      message: message
    }.merge(fields.compact)

    Rails.logger.public_send(level, payload)
  end
end

