FactoryBot.define do
  factory :order do
    customer_id { 1 }
    product_name { "Mouse" }
    quantity { 2 }
    price_cents { 1999 }
    currency { "COP" }
    status { "created" }
    customer_snapshot { { "customer_name" => "Ana Gomez", "address" => "Calle 123, Bogota" } }
  end
end

