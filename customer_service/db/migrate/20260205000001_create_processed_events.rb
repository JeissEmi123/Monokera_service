class CreateProcessedEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :processed_events, id: false do |t|
      t.uuid :event_id, null: false, primary_key: true
      t.string :event_type, null: false
      t.datetime :processed_at, null: false
      t.string :payload_hash
    end
  end
end

