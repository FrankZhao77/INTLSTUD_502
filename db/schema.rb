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

ActiveRecord::Schema[8.1].define(version: 2026_11_03_000003) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "access_requests", force: :cascade do |t|
    t.string "approval_choice"
    t.string "country"
    t.datetime "created_at", null: false
    t.datetime "decided_at"
    t.bigint "decided_by_user_id"
    t.string "email", null: false
    t.string "google_uid"
    t.integer "graduation_year"
    t.bigint "linked_alumnus_id"
    t.string "name", null: false
    t.string "phone"
    t.jsonb "positions", default: [], null: false
    t.string "profession"
    t.string "requested_role", default: "member", null: false
    t.boolean "share_contact_info", default: true, null: false
    t.string "status", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.index ["decided_by_user_id"], name: "index_access_requests_on_decided_by_user_id"
    t.index ["email", "status"], name: "index_access_requests_on_email_and_status", unique: true, where: "((status)::text = 'pending'::text)"
    t.index ["linked_alumnus_id"], name: "index_access_requests_on_linked_alumnus_id"
    t.index ["status"], name: "index_access_requests_on_status"
    t.index ["user_id"], name: "index_access_requests_on_user_id"
    t.check_constraint "btrim(name::text) <> ''::text", name: "access_requests_name_present"
    t.check_constraint "email::text = lower(btrim(email::text)) AND email::text <> ''::text", name: "access_requests_normalized_email"
    t.check_constraint "graduation_year >= 1900 AND graduation_year <= 2100", name: "access_requests_valid_year"
    t.check_constraint "jsonb_typeof(positions) = 'array'::text", name: "access_requests_positions_array"
    t.check_constraint "requested_role::text = 'member'::text", name: "access_requests_valid_role"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying::text, 'approved'::character varying::text, 'rejected'::character varying::text])", name: "access_requests_valid_status"
  end

  create_table "alumni", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "created_by_user_id", null: false
    t.datetime "deleted_at"
    t.bigint "deleted_by_user_id"
    t.string "first_name", null: false
    t.integer "graduation_year"
    t.string "last_name", null: false
    t.string "nationality"
    t.string "profession"
    t.boolean "share_contact_info", default: true, null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_user_id", null: false
    t.bigint "user_id"
    t.index ["created_by_user_id"], name: "index_alumni_on_created_by_user_id"
    t.index ["deleted_at"], name: "index_alumni_on_deleted_at"
    t.index ["deleted_by_user_id"], name: "index_alumni_on_deleted_by_user_id"
    t.index ["last_name", "first_name"], name: "index_alumni_on_last_name_and_first_name"
    t.index ["updated_by_user_id"], name: "index_alumni_on_updated_by_user_id"
    t.index ["user_id"], name: "index_alumni_on_user_id", unique: true
    t.check_constraint "graduation_year >= 1900 AND graduation_year <= 2100", name: "alumni_graduation_year_check"
  end

  create_table "alumni_positions", force: :cascade do |t|
    t.bigint "alumnus_id", null: false
    t.datetime "created_at", null: false
    t.integer "end_year"
    t.integer "start_year"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index "alumnus_id, lower((title)::text), start_year", name: "index_alumni_positions_uniqueness", unique: true
    t.index ["alumnus_id"], name: "index_alumni_positions_on_alumnus_id"
    t.check_constraint "btrim(title::text) <> ''::text", name: "alumni_positions_title_present"
    t.check_constraint "end_year IS NULL OR end_year >= start_year", name: "alumni_positions_year_order_check"
  end

  create_table "contact_methods", force: :cascade do |t|
    t.bigint "alumnus_id", null: false
    t.string "contact_type", null: false
    t.string "contact_value", null: false
    t.datetime "created_at", null: false
    t.boolean "is_primary", default: false, null: false
    t.datetime "updated_at", null: false
    t.index ["alumnus_id", "contact_type"], name: "index_contact_methods_one_primary_per_type", unique: true, where: "is_primary"
    t.index ["alumnus_id"], name: "index_contact_methods_on_alumnus_id"
    t.check_constraint "contact_type::text = ANY (ARRAY['email'::character varying::text, 'phone'::character varying::text, 'linkedin'::character varying::text, 'other'::character varying::text])", name: "contact_methods_contact_type_check"
  end

  create_table "users", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "avatar_url"
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "first_name", null: false
    t.string "google_uid"
    t.string "last_name", null: false
    t.string "password_digest"
    t.boolean "public_test_account", default: false, null: false
    t.string "role", default: "member", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["google_uid"], name: "index_users_on_google_uid", unique: true
    t.check_constraint "role::text = ANY (ARRAY['manager'::character varying::text, 'member'::character varying::text])", name: "users_role_check"
  end

  add_foreign_key "access_requests", "alumni", column: "linked_alumnus_id"
  add_foreign_key "access_requests", "users"
  add_foreign_key "access_requests", "users", column: "decided_by_user_id"
  add_foreign_key "alumni", "users", column: "created_by_user_id", on_delete: :restrict
  add_foreign_key "alumni", "users", column: "deleted_by_user_id"
  add_foreign_key "alumni", "users", column: "updated_by_user_id", on_delete: :restrict
  add_foreign_key "alumni", "users", on_delete: :nullify
  add_foreign_key "alumni_positions", "alumni", on_delete: :cascade
  add_foreign_key "contact_methods", "alumni", on_delete: :cascade
end
