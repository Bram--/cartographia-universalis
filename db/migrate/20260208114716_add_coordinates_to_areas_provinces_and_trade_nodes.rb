class AddCoordinatesToAreasProvincesAndTradeNodes < ActiveRecord::Migration[8.0]
  def change
    # Provinces - AI detected
    add_column :provinces, :ai_x, :integer
    add_column :provinces, :ai_y, :integer
    # Provinces - Human verified
    add_column :provinces, :verified_x, :integer
    add_column :provinces, :verified_y, :integer
    add_column :provinces, :verified_at, :datetime

    # Trade nodes - AI detected
    add_column :trade_nodes, :ai_x, :integer
    add_column :trade_nodes, :ai_y, :integer
    # Trade nodes - Human verified
    add_column :trade_nodes, :verified_x, :integer
    add_column :trade_nodes, :verified_y, :integer
    add_column :trade_nodes, :verified_at, :datetime
  end
end
