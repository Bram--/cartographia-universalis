class CreateRealms < ActiveRecord::Migration[8.0]
  def change
    create_table :realms do |t|
      t.string :name
      t.references :capital_area, null: true, foreign_key: { to_table: :areas }

      t.timestamps
    end

    add_index :realms, :name, unique: true
  end
end
