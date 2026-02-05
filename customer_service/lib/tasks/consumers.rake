namespace :consumers do
  desc "Run RabbitMQ consumer for order.created.v1"
  task order_created: :environment do
    Interfaces::Consumers::OrderCreatedConsumer.new.start
  end
end

