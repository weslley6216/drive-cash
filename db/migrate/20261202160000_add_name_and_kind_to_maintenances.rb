class AddNameAndKindToMaintenances < ActiveRecord::Migration[8.1]
  def change
    add_column :maintenances, :name, :string
    add_column :maintenances, :name_key, :string
    add_column :maintenances, :kind, :string
    remove_index :maintenances, [:vehicle_id, :category], unique: true
    add_index :maintenances, [:vehicle_id, :name_key], unique: true
    change_column_null :maintenances, :category, true
    change_column_default :maintenances, :category, from: 4, to: nil
  end
end
