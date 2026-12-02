class CreateStudySessionReviews < ActiveRecord::Migration[8.0]
  def change
    create_table :study_session_reviews do |t|
      t.references :study_session, null: false, foreign_key: true, index: false
      t.references :word_part, null: false, foreign_key: true
      t.string :result, null: false
      t.timestamps
      t.index [ :study_session_id, :word_part_id ], unique: true
      t.check_constraint "result IN ('mastered', 'needs_work')", name: "study_session_reviews_result_valid"
    end
  end
end
