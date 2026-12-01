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

ActiveRecord::Schema[8.1].define(version: 202612010008) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "vector"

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

  create_table "audit_events", force: :cascade do |t|
    t.bigint "actor_id"
    t.string "action", null: false
    t.string "auditable_type", null: false
    t.bigint "auditable_id", null: false
    t.jsonb "details", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "index_audit_events_on_actor_id"
    t.index ["auditable_type", "auditable_id"], name: "index_audit_events_on_auditable"
  end

  create_table "resource_chunks", force: :cascade do |t|
    t.bigint "resource_id", null: false
    t.integer "ordinal", null: false
    t.text "content", null: false
    t.vector "embedding", limit: 1536, null: false
    t.string "embedding_model", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["embedding"], name: "index_resource_chunks_on_embedding", opclass: :vector_cosine_ops, using: :hnsw
    t.index ["resource_id", "ordinal"], name: "index_resource_chunks_on_resource_id_and_ordinal", unique: true
    t.index ["resource_id"], name: "index_resource_chunks_on_resource_id"
  end

  create_table "resources", force: :cascade do |t|
    t.string "title", null: false
    t.string "slug", null: false
    t.text "body", null: false
    t.string "published_url"
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "indexing_status", default: "pending", null: false
    t.string "indexing_error"
    t.datetime "indexed_at"
    t.index ["slug"], name: "index_resources_on_slug", unique: true
  end

  create_table "source_versions", force: :cascade do |t|
    t.bigint "source_id", null: false
    t.string "label", null: false
    t.text "extracted_text"
    t.text "meaningful_changes", default: [], null: false, array: true
    t.integer "status", default: 0, null: false
    t.text "failure_message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "change_summary"
    t.index ["source_id"], name: "index_source_versions_on_source_id"
  end

  create_table "sources", force: :cascade do |t|
    t.string "title", null: false
    t.string "source_url"
    t.string "owner"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "suggestions", force: :cascade do |t|
    t.bigint "source_version_id", null: false
    t.bigint "resource_id", null: false
    t.bigint "reviewed_by_id"
    t.string "status", default: "pending", null: false
    t.string "decision"
    t.text "rationale"
    t.text "source_evidence"
    t.text "resource_evidence"
    t.datetime "due_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["resource_id"], name: "index_suggestions_on_resource_id"
    t.index ["reviewed_by_id"], name: "index_suggestions_on_reviewed_by_id"
    t.index ["source_version_id"], name: "index_suggestions_on_source_version_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", null: false
    t.string "password_digest", null: false
    t.string "name", null: false
    t.integer "role", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "audit_events", "users", column: "actor_id"
  add_foreign_key "resource_chunks", "resources", on_delete: :cascade
  add_foreign_key "source_versions", "sources"
  add_foreign_key "suggestions", "resources"
  add_foreign_key "suggestions", "source_versions"
  add_foreign_key "suggestions", "users", column: "reviewed_by_id"
end
