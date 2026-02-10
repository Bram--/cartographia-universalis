class AddIsElectoralAreaToAreas < ActiveRecord::Migration[8.0]
  def change
    add_column :areas, :is_electoral_area, :boolean, default: false
  end
end
