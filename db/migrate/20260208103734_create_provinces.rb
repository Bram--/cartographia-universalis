class CreateProvinces < ActiveRecord::Migration[8.0]
  def change
    create_table :provinces do |t|
      t.references :area, null: false, foreign_key: true
      t.references :owner_realm_1444, null: true, foreign_key: { to_table: :realms }
      t.references :owner_realm_1618, null: true, foreign_key: { to_table: :realms }
      t.string :name
      t.integer :province_size, default: 0, null: false
      t.boolean :has_port, default: false

      t.timestamps
    end

    add_index :provinces, :name, unique: true
  end
end
