require "json"
require "time"

class JsonLogFormatter < ::Logger::Formatter
  def initialize(service:)
    @service = service
    super()
  end

  def call(severity, time, _progname, msg)
    payload = base_payload(severity: severity, time: time).merge(normalize_message(msg))
    "#{payload.to_json}\n"
  end

  private

  def base_payload(severity:, time:)
    {
      timestamp: time.utc.iso8601(3),
      level: severity,
      service: @service,
      trace_id: current_trace_id
    }.compact
  end

  def normalize_message(msg)
    case msg
    when String
      { message: msg }
    when Hash
      msg
    else
      { message: msg.inspect }
    end
  end

  def current_trace_id
    return unless defined?(Current)

    Current.trace_id
  rescue StandardError
    nil
  end
end
