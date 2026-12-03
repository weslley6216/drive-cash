class FinalizeMaintenanceNames < ActiveRecord::Migration[8.1]
  def change
    change_column_null :maintenances, :name, false
    change_column_null :maintenances, :name_key, false
    change_column_null :maintenances, :kind, false
    remove_column :maintenances, :category, :integer
  end
end
