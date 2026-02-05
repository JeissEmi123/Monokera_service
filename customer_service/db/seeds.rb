return if Rails.env.test?

now = Time.current

customers = [
  { id: 1, customer_name: "Ana Gomez", address: "Calle 123, Bogota", orders_count: 0, created_at: now, updated_at: now },
  { id: 2, customer_name: "Luis Martinez", address: "Carrera 45, Medellin", orders_count: 0, created_at: now, updated_at: now },
  { id: 3, customer_name: "Marta Rodriguez", address: "Av. 10, Cali", orders_count: 0, created_at: now, updated_at: now },
  { id: 4, customer_name: "Carlos Perez", address: "Calle 80, Barranquilla", orders_count: 0, created_at: now, updated_at: now },
  { id: 5, customer_name: "Daniela Torres", address: "Cra. 7, Bucaramanga", orders_count: 0, created_at: now, updated_at: now },
  { id: 6, customer_name: "Juan Ramirez", address: "Calle 26, Bogota", orders_count: 0, created_at: now, updated_at: now },
  { id: 7, customer_name: "Sofia Castillo", address: "Av. 3N, Pereira", orders_count: 0, created_at: now, updated_at: now },
  { id: 8, customer_name: "Andres Vargas", address: "Calle 5, Manizales", orders_count: 0, created_at: now, updated_at: now },
  { id: 9, customer_name: "Valentina Silva", address: "Cra. 21, Cartagena", orders_count: 0, created_at: now, updated_at: now },
  { id: 10, customer_name: "Felipe Herrera", address: "Av. Las Americas, Cucuta", orders_count: 0, created_at: now, updated_at: now }
]

customers.each do |attrs|
  record = Customer.find_or_initialize_by(id: attrs.fetch(:id))
  record.customer_name = attrs.fetch(:customer_name)
  record.address = attrs.fetch(:address)
  record.orders_count = attrs.fetch(:orders_count)
  record.save!
end
