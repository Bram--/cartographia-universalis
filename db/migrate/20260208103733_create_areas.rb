class CreateAreas < ActiveRecord::Migration[8.0]
  def change
    create_table :areas do |t|
      t.string :name
      t.references :religion_1444, null: true, foreign_key: { to_table: :religions }
      t.references :religion_1618, null: true, foreign_key: { to_table: :religions }
      t.json :polygon_coordinates, default: []

      t.timestamps
    end

    add_index :areas, :name, unique: true
  end
end
