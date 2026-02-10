class AddIsGoldProvinceToProvinces < ActiveRecord::Migration[8.0]
  def change
    add_column :provinces, :is_gold_province, :boolean, default: false
  end
end
