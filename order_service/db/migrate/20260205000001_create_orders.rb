class CreateOrders < ActiveRecord::Migration[8.1]
  def change
    create_table :orders, id: :uuid do |t|
      t.integer :customer_id, null: false
      t.string :product_name, null: false
      t.integer :quantity, null: false
      t.integer :price_cents, null: false
      t.string :currency, null: false, default: "COP"
      t.string :status, null: false
      t.jsonb :customer_snapshot, null: false, default: {}
      t.timestamps
    end

    add_index :orders, %i[customer_id created_at]
  end
end

