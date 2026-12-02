class ConstrainWordPartsLabelAndStatus < ActiveRecord::Migration[8.0]
  def change
    change_column_null :word_parts, :label, false
    add_check_constraint :word_parts, "status IN ('mastered', 'needs_work')", name: "word_parts_status_valid"
  end
end
