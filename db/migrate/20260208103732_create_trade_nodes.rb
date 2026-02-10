class CreateTradeNodes < ActiveRecord::Migration[8.0]
  def change
    create_table :trade_nodes do |t|
      t.string :name
      t.boolean :is_maritime, default: false

      t.timestamps
    end

    add_index :trade_nodes, :name, unique: true
  end
end
