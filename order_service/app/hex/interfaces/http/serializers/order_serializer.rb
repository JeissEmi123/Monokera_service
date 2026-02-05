require "bigdecimal"

module Interfaces
  module Http
    module Serializers
      class OrderSerializer
        def initialize(order)
          @order = order
        end

        def as_json(*)
          {
            id: @order.id,
            customer_id: @order.customer_id,
            product_name: @order.product_name,
            quantity: @order.quantity,
            price: decimal_price,
            price_cents: @order.price_cents,
            currency: @order.currency,
            status: @order.status,
            customer_snapshot: @order.customer_snapshot,
            created_at: @order.created_at&.iso8601
          }
        end

        private

        def decimal_price
          format("%.2f", @order.price_cents.to_f / 100)
        end
      end
    end
  end
end

