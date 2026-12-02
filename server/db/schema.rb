# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2026_12_02_045511) do
  create_table "phonics_levels", force: :cascade do |t|
    t.integer "level_number", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["level_number"], name: "index_phonics_levels_on_level_number", unique: true
  end

  create_table "study_session_reviews", force: :cascade do |t|
    t.integer "study_session_id", null: false
    t.integer "word_part_id", null: false
    t.string "result", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["study_session_id", "word_part_id"], name: "idx_on_study_session_id_word_part_id_91ed82e368", unique: true
    t.index ["word_part_id"], name: "index_study_session_reviews_on_word_part_id"
    t.check_constraint "result IN ('mastered', 'needs_work')", name: "study_session_reviews_result_valid"
  end

  create_table "study_sessions", force: :cascade do |t|
    t.integer "phonics_level_id", null: false
    t.datetime "started_at", null: false
    t.datetime "ended_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["phonics_level_id"], name: "index_study_sessions_on_phonics_level_id"
    t.check_constraint "ended_at IS NULL OR ended_at >= started_at", name: "study_sessions_ended_after_started"
  end

  create_table "word_parts", force: :cascade do |t|
    t.integer "phonics_level_id", null: false
    t.string "label", null: false
    t.integer "position"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "status"
    t.index ["phonics_level_id"], name: "index_word_parts_on_phonics_level_id"
    t.check_constraint "status IN ('mastered', 'needs_work')", name: "word_parts_status_valid"
  end

  add_foreign_key "study_session_reviews", "study_sessions"
  add_foreign_key "study_session_reviews", "word_parts"
  add_foreign_key "study_sessions", "phonics_levels"
  add_foreign_key "word_parts", "phonics_levels"
end
