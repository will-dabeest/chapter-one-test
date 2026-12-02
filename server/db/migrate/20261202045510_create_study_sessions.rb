class CreateStudySessions < ActiveRecord::Migration[8.0]
  def change
    create_table :study_sessions do |t|
      t.references :phonics_level, null: false, foreign_key: true
      t.datetime :started_at, null: false
      t.datetime :ended_at
      t.timestamps
      t.check_constraint "ended_at IS NULL OR ended_at >= started_at", name: "study_sessions_ended_after_started"
    end
  end
end
