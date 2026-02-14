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

ActiveRecord::Schema[8.0].define(version: 2026_02_14_223926) do
  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "admin_users", force: :cascade do |t|
    t.string "email"
    t.string "password_digest"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_admin_users_on_email", unique: true
  end

  create_table "areas", force: :cascade do |t|
    t.string "name"
    t.integer "religion_1444_id"
    t.integer "religion_1618_id"
    t.json "polygon_coordinates", default: []
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "estimated_provinces", default: 0, null: false
    t.boolean "is_electoral_area", default: false
    t.index ["name"], name: "index_areas_on_name", unique: true
    t.index ["religion_1444_id"], name: "index_areas_on_religion_1444_id"
    t.index ["religion_1618_id"], name: "index_areas_on_religion_1618_id"
  end

  create_table "problem_reports", force: :cascade do |t|
    t.string "reported_type"
    t.string "era"
    t.text "description"
    t.datetime "resolved_at"
    t.integer "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_problem_reports_on_user_id"
  end

  create_table "provinces", force: :cascade do |t|
    t.integer "area_id", null: false
    t.integer "owner_realm_1444_id"
    t.integer "owner_realm_1618_id"
    t.string "name"
    t.integer "province_size_1444"
    t.boolean "has_port", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "ai_x"
    t.integer "ai_y"
    t.integer "verified_x"
    t.integer "verified_y"
    t.datetime "verified_at"
    t.boolean "is_gold_province", default: false
    t.boolean "is_island_province", default: false
    t.integer "province_size_1618"
    t.index ["area_id"], name: "index_provinces_on_area_id"
    t.index ["name"], name: "index_provinces_on_name", unique: true
    t.index ["owner_realm_1444_id"], name: "index_provinces_on_owner_realm_1444_id"
    t.index ["owner_realm_1618_id"], name: "index_provinces_on_owner_realm_1618_id"
  end

  create_table "realms", force: :cascade do |t|
    t.string "name"
    t.integer "capital_area_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "shield_image_url"
    t.binary "shield_embedding"
    t.index ["capital_area_id"], name: "index_realms_on_capital_area_id"
    t.index ["name"], name: "index_realms_on_name", unique: true
  end

  create_table "religions", force: :cascade do |t|
    t.string "name"
    t.string "group"
    t.string "color"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_religions_on_name", unique: true
  end

  create_table "seas", force: :cascade do |t|
    t.string "name"
    t.integer "verified_x"
    t.integer "verified_y"
    t.integer "trade_protection_slots"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "trade_nodes", force: :cascade do |t|
    t.string "name"
    t.boolean "is_maritime", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "ai_x"
    t.integer "ai_y"
    t.integer "verified_x"
    t.integer "verified_y"
    t.datetime "verified_at"
    t.index ["name"], name: "index_trade_nodes_on_name", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "areas", "religions", column: "religion_1444_id"
  add_foreign_key "areas", "religions", column: "religion_1618_id"
  add_foreign_key "provinces", "areas"
  add_foreign_key "provinces", "realms", column: "owner_realm_1444_id"
  add_foreign_key "provinces", "realms", column: "owner_realm_1618_id"
  add_foreign_key "realms", "areas", column: "capital_area_id"
end
