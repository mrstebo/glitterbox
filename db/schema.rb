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

ActiveRecord::Schema[8.1].define(version: 2026_12_06_210604) do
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

  create_table "announcements", force: :cascade do |t|
    t.string "title", null: false
    t.text "body", default: "", null: false
    t.datetime "starts_at", null: false
    t.datetime "ends_at"
    t.integer "created_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_announcements_on_created_by_id"
    t.index ["starts_at", "ends_at"], name: "index_announcements_on_starts_at_and_ends_at"
  end

  create_table "appeals", force: :cascade do |t|
    t.integer "moderation_case_id", null: false
    t.text "note"
    t.string "outcome"
    t.datetime "decided_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["moderation_case_id"], name: "index_appeals_on_moderation_case_id", unique: true
  end

  create_table "blocked_pictures", force: :cascade do |t|
    t.string "fingerprint", null: false
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["fingerprint"], name: "index_blocked_pictures_on_fingerprint"
  end

  create_table "bulletins", force: :cascade do |t|
    t.integer "profile_id", null: false
    t.text "body", null: false
    t.string "state", default: "checking", null: false
    t.json "scores", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["profile_id"], name: "index_bulletins_on_profile_id"
    t.index ["state", "created_at"], name: "index_bulletins_on_state_and_created_at"
  end

  create_table "competition_entries", force: :cascade do |t|
    t.integer "competition_id", null: false
    t.integer "profile_id", null: false
    t.json "snapshot", default: {}, null: false
    t.integer "votes_counted"
    t.integer "place"
    t.datetime "disqualified_at"
    t.string "disqualified_reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["competition_id", "profile_id"], name: "index_competition_entries_on_competition_id_and_profile_id", unique: true
    t.index ["competition_id"], name: "index_competition_entries_on_competition_id"
    t.index ["profile_id"], name: "index_competition_entries_on_profile_id"
  end

  create_table "competition_votes", force: :cascade do |t|
    t.integer "competition_id", null: false
    t.integer "voter_id", null: false
    t.integer "competition_entry_id", null: false
    t.string "ip_address"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["competition_entry_id"], name: "index_competition_votes_on_competition_entry_id"
    t.index ["competition_id", "voter_id"], name: "index_competition_votes_on_competition_id_and_voter_id", unique: true
    t.index ["competition_id"], name: "index_competition_votes_on_competition_id"
    t.index ["voter_id"], name: "index_competition_votes_on_voter_id"
  end

  create_table "competitions", force: :cascade do |t|
    t.string "title", null: false
    t.string "slug", null: false
    t.text "description", default: "", null: false
    t.string "theme", null: false
    t.datetime "entries_open_at", null: false
    t.datetime "voting_opens_at", null: false
    t.datetime "voting_closes_at", null: false
    t.datetime "finished_at"
    t.integer "created_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_competitions_on_created_by_id"
    t.index ["slug"], name: "index_competitions_on_slug", unique: true
    t.check_constraint "entries_open_at < voting_opens_at AND voting_opens_at < voting_closes_at", name: "competitions_dates_in_order"
  end

  create_table "friend_requests", force: :cascade do |t|
    t.integer "requester_id", null: false
    t.integer "recipient_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["recipient_id"], name: "index_friend_requests_on_recipient_id"
    t.index ["requester_id", "recipient_id"], name: "index_friend_requests_on_requester_id_and_recipient_id", unique: true
    t.index ["requester_id"], name: "index_friend_requests_on_requester_id"
    t.check_constraint "requester_id <> recipient_id", name: "friend_requests_not_yourself"
  end

  create_table "friendships", force: :cascade do |t|
    t.integer "profile_id", null: false
    t.integer "friend_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["friend_id"], name: "index_friendships_on_friend_id"
    t.index ["profile_id", "friend_id"], name: "index_friendships_on_profile_id_and_friend_id", unique: true
    t.index ["profile_id"], name: "index_friendships_on_profile_id"
    t.check_constraint "profile_id <> friend_id", name: "friendships_not_yourself"
  end

  create_table "moderation_actions", force: :cascade do |t|
    t.integer "moderation_case_id", null: false
    t.integer "moderator_id"
    t.string "action", null: false
    t.text "reason"
    t.datetime "created_at", null: false
    t.index ["moderation_case_id"], name: "index_moderation_actions_on_moderation_case_id"
    t.index ["moderator_id"], name: "index_moderation_actions_on_moderator_id"
  end

  create_table "moderation_cases", force: :cascade do |t|
    t.integer "profile_id", null: false
    t.string "subject", null: false
    t.string "source", null: false
    t.string "state", default: "open", null: false
    t.string "outcome"
    t.json "scores", default: {}, null: false
    t.text "snapshot"
    t.bigint "blob_id"
    t.text "reason"
    t.datetime "closed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "bulletin_id"
    t.index ["bulletin_id"], name: "index_moderation_cases_on_bulletin_id"
    t.index ["profile_id", "subject", "state"], name: "index_moderation_cases_on_profile_id_and_subject_and_state"
    t.index ["profile_id"], name: "index_moderation_cases_on_profile_id"
  end

  create_table "profiles", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "username", null: false
    t.string "display_name", null: false
    t.text "about_me"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.json "theme", default: {}, null: false
    t.string "mood"
    t.json "interests", default: {}, null: false
    t.string "now_playing_url"
    t.json "layout", default: {}, null: false
    t.json "hidden_parts", default: [], null: false
    t.datetime "suspended_at"
    t.json "checked_digests", default: {}, null: false
    t.boolean "show_on_home", default: false, null: false
    t.integer "upvotes_count", default: 0, null: false
    t.float "upvote_score", default: 0.0, null: false
    t.integer "views_count", default: 0, null: false
    t.index ["show_on_home"], name: "index_profiles_on_show_on_home"
    t.index ["upvote_score"], name: "index_profiles_on_upvote_score"
    t.index ["user_id"], name: "index_profiles_on_user_id", unique: true
    t.index ["username"], name: "index_profiles_on_username", unique: true
  end

  create_table "reports", force: :cascade do |t|
    t.integer "moderation_case_id", null: false
    t.integer "reporter_id", null: false
    t.string "reason", null: false
    t.text "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["moderation_case_id", "reporter_id"], name: "index_reports_on_moderation_case_id_and_reporter_id", unique: true
    t.index ["moderation_case_id"], name: "index_reports_on_moderation_case_id"
    t.index ["reporter_id"], name: "index_reports_on_reporter_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "top_friends", force: :cascade do |t|
    t.integer "profile_id", null: false
    t.integer "friend_id", null: false
    t.integer "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["friend_id"], name: "index_top_friends_on_friend_id"
    t.index ["profile_id", "friend_id"], name: "index_top_friends_on_profile_id_and_friend_id", unique: true
    t.index ["profile_id", "position"], name: "index_top_friends_on_profile_id_and_position", unique: true
    t.index ["profile_id"], name: "index_top_friends_on_profile_id"
    t.check_constraint "position BETWEEN 1 AND 8", name: "top_friends_position_range"
  end

  create_table "upvotes", force: :cascade do |t|
    t.integer "voter_id", null: false
    t.integer "profile_id", null: false
    t.string "ip_address"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["profile_id", "created_at"], name: "index_upvotes_on_profile_id_and_created_at"
    t.index ["profile_id"], name: "index_upvotes_on_profile_id"
    t.index ["voter_id", "profile_id"], name: "index_upvotes_on_voter_id_and_profile_id", unique: true
    t.index ["voter_id"], name: "index_upvotes_on_voter_id"
    t.check_constraint "voter_id <> profile_id", name: "upvotes_not_yourself"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "moderator", default: false, null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  create_table "waitlist_entries", force: :cascade do |t|
    t.string "email", null: false
    t.string "username", null: false
    t.datetime "confirmed_at"
    t.datetime "notified_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_waitlist_entries_on_email", unique: true
    t.index ["username"], name: "index_waitlist_entries_on_username"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "announcements", "users", column: "created_by_id"
  add_foreign_key "appeals", "moderation_cases"
  add_foreign_key "bulletins", "profiles"
  add_foreign_key "competition_entries", "competitions"
  add_foreign_key "competition_entries", "profiles"
  add_foreign_key "competition_votes", "competition_entries"
  add_foreign_key "competition_votes", "competitions"
  add_foreign_key "competition_votes", "profiles", column: "voter_id"
  add_foreign_key "competitions", "users", column: "created_by_id"
  add_foreign_key "friend_requests", "profiles", column: "recipient_id"
  add_foreign_key "friend_requests", "profiles", column: "requester_id"
  add_foreign_key "friendships", "profiles"
  add_foreign_key "friendships", "profiles", column: "friend_id"
  add_foreign_key "moderation_actions", "moderation_cases"
  add_foreign_key "moderation_actions", "users", column: "moderator_id"
  add_foreign_key "moderation_cases", "bulletins"
  add_foreign_key "moderation_cases", "profiles"
  add_foreign_key "profiles", "users"
  add_foreign_key "reports", "moderation_cases"
  add_foreign_key "reports", "profiles", column: "reporter_id"
  add_foreign_key "sessions", "users"
  add_foreign_key "top_friends", "profiles"
  add_foreign_key "top_friends", "profiles", column: "friend_id"
  add_foreign_key "upvotes", "profiles"
  add_foreign_key "upvotes", "profiles", column: "voter_id"
end
