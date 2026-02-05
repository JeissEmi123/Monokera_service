module Interfaces
  module Http
    class OrdersController < ApplicationController
      def create
        order = Application::Orders::CreateOrder.new.call(**create_params, trace_id: Current.trace_id)
        render json: Serializers::OrderSerializer.new(order).as_json, status: :created
      end

      def index
        customer_id = Integer(params.require(:customer_id))
        orders = Order.where(customer_id: customer_id).order(created_at: :desc)
        render json: orders.map { |o| Serializers::OrderSerializer.new(o).as_json }, status: :ok
      end

      private

      def create_params
        payload = params.key?(:customer_id) ? params : params.require(:order)
        permitted = payload.permit(:customer_id, :product_name, :quantity, :price, :status, :currency)
        {
          customer_id: permitted.fetch(:customer_id),
          product_name: permitted.fetch(:product_name),
          quantity: permitted.fetch(:quantity),
          price: permitted.fetch(:price),
          status: permitted.fetch(:status),
          currency: permitted[:currency]
        }
      end
    end
  end
end
