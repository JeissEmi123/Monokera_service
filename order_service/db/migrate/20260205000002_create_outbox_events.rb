class CreateOutboxEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :outbox_events, id: :uuid do |t|
      t.string :aggregate_type, null: false
      t.uuid :aggregate_id, null: false
      t.string :event_type, null: false
      t.string :routing_key, null: false
      t.jsonb :payload, null: false
      t.string :status, null: false, default: "pending"
      t.integer :attempts, null: false, default: 0
      t.text :last_error
      t.datetime :published_at
      t.timestamps
    end

    add_index :outbox_events, %i[status created_at]
    add_index :outbox_events, %i[aggregate_type aggregate_id]
  end
end

