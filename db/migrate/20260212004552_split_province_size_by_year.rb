class SplitProvinceSizeByYear < ActiveRecord::Migration[8.0]
  def change
    rename_column :provinces, :province_size, :province_size_1444
    add_column :provinces, :province_size_1618, :integer, default: 0, null: false
  end
end
