require "faraday"
require "faraday/retry"
require "json"

module Infrastructure
  module Customers
    class CustomerServiceClient
      class Error < StandardError; end
      class NotFound < Error; end
      class Unavailable < Error; end

      def initialize(
        base_url: ENV.fetch("CUSTOMER_SERVICE_URL"),
        open_timeout: ENV.fetch("CUSTOMER_SERVICE_OPEN_TIMEOUT", "1.0").to_f,
        timeout: ENV.fetch("CUSTOMER_SERVICE_TIMEOUT", "2.0").to_f,
        retries: ENV.fetch("CUSTOMER_SERVICE_RETRIES", "2").to_i
      )
        @base_url = base_url
        @open_timeout = open_timeout
        @timeout = timeout
        @retries = retries
      end

      def fetch_customer(customer_id:, trace_id:)
        res = connection(trace_id: trace_id).get("/customers/#{customer_id}")

        case res.status
        when 200
          JSON.parse(res.body)
        when 404
          raise NotFound, "customer_id=#{customer_id} not found"
        else
          raise Unavailable, "customer service status=#{res.status} body=#{res.body.to_s[0, 300]}"
        end
      rescue Faraday::TimeoutError, Faraday::ConnectionFailed => e
        raise Unavailable, "customer service unavailable: #{e.class}: #{e.message}"
      rescue JSON::ParserError => e
        raise Unavailable, "customer service invalid json: #{e.message}"
      end

      private

      def connection(trace_id:)
        Faraday.new(url: @base_url) do |f|
          f.request(
            :retry,
            max: @retries,
            interval: 0.05,
            interval_randomness: 0.5,
            backoff_factor: 2,
            exceptions: [Faraday::TimeoutError, Faraday::ConnectionFailed]
          )
          f.options.open_timeout = @open_timeout
          f.options.timeout = @timeout
          f.headers["Accept"] = "application/json"
          f.headers["X-Request-Id"] = trace_id if trace_id
          f.adapter Faraday.default_adapter
        end
      end
    end
  end
end

