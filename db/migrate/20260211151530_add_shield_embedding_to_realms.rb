class AddShieldEmbeddingToRealms < ActiveRecord::Migration[8.0]
  def change
    add_column :realms, :shield_embedding, :binary
  end
end
