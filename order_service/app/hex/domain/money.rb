require "bigdecimal"

module Domain
  class Money
    class InvalidAmount < StandardError; end

    def self.cents_from_decimal(value)
      amount = BigDecimal(value.to_s)
      (amount * 100).round(0).to_i
    rescue ArgumentError
      raise InvalidAmount, "invalid money amount: #{value.inspect}"
    end
  end
end

