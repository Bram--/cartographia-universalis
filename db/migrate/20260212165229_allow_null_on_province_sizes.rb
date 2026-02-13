class AllowNullOnProvinceSizes < ActiveRecord::Migration[8.0]
  def change
    change_column_null :provinces, :province_size_1444, true
    change_column_null :provinces, :province_size_1618, true

    change_column_default :provinces, :province_size_1444, from: 0, to: nil
    change_column_default :provinces, :province_size_1618, from: 0, to: nil
  end
end
