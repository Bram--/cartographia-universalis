class CreateSeas < ActiveRecord::Migration[8.0]
  def change
    create_table :seas do |t|
      t.string :name
      t.integer :verified_x
      t.integer :verified_y
      t.integer :trade_protection_slots

      t.timestamps
    end
  end
end
