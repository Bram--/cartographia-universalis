class AddEstimatedProvincesToAreas < ActiveRecord::Migration[8.0]
  def change
    add_column :areas, :estimated_provinces, :integer, default: 0, null: false
  end
end
