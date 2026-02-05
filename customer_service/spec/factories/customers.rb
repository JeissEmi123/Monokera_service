FactoryBot.define do
  factory :customer do
    id { 1 }
    customer_name { "Ana Gomez" }
    address { "Calle 123, Bogota" }
    orders_count { 0 }
  end
end

