class CreateReligions < ActiveRecord::Migration[8.0]
  def change
    create_table :religions do |t|
      t.string :name
      t.string :group
      t.string :color

      t.timestamps
    end

    add_index :religions, :name, unique: true
  end
end
