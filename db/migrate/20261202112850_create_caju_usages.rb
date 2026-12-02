class CreateCajuUsages < ActiveRecord::Migration[8.1]
  def change
    create_table :caju_usages do |t|
      t.references :user, null: false, foreign_key: true
      t.date :month, null: false
      t.integer :messages_count, null: false, default: 0

      t.timestamps
    end

    add_index :caju_usages, [:user_id, :month], unique: true
  end
end
