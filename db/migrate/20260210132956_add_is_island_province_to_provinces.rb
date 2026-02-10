class AddIsIslandProvinceToProvinces < ActiveRecord::Migration[8.0]
  def change
    add_column :provinces, :is_island_province, :boolean, default: false
  end
end
