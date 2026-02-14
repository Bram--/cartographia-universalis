class CreateProblemReports < ActiveRecord::Migration[8.0]
  def change
    create_table :problem_reports do |t|
      t.string :reported_type # Realm, Province, Sea, etc.
      t.string :era
      t.text :description
      t.datetime :resolved_at
      t.references :user # If you want to track the reporter

      t.timestamps
    end
  end
end
