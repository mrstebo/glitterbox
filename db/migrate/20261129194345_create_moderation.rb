class CreateModeration < ActiveRecord::Migration[8.1]
  def change
    # One thing that needs (or needed) a decision: a picture, a piece of text,
    # or a whole profile someone reported.
    create_table :moderation_cases do |t|
      t.references :profile, null: false, foreign_key: true
      t.string :subject, null: false     # avatar, about_me, display_name, interests or profile
      t.string :source, null: false      # classifier, report or block_list
      t.string :state, null: false, default: "open"
      t.string :outcome                  # approved, hidden, name_reset, suspended or dismissed
      t.json :scores, null: false, default: {}
      t.text :snapshot                   # the text as it was when it was flagged
      t.bigint :blob_id                  # the picture, for picture cases
      t.text :reason                     # what the owner is told
      t.datetime :closed_at
      t.timestamps
    end
    add_index :moderation_cases, %i[profile_id subject state]

    create_table :reports do |t|
      t.references :moderation_case, null: false, foreign_key: true
      t.references :reporter, null: false, foreign_key: { to_table: :profiles }
      t.string :reason, null: false
      t.text :note
      t.timestamps
    end
    add_index :reports, %i[moderation_case_id reporter_id], unique: true

    # Every decision, by a person or by the classifier (moderator_id is nil).
    # Never edited or deleted.
    create_table :moderation_actions do |t|
      t.references :moderation_case, null: false, foreign_key: true
      t.references :moderator, foreign_key: { to_table: :users }
      t.string :action, null: false
      t.text :reason
      t.datetime :created_at, null: false
    end

    create_table :appeals do |t|
      t.references :moderation_case, null: false, foreign_key: true, index: { unique: true }
      t.text :note
      t.string :outcome                  # upheld or overturned
      t.datetime :decided_at
      t.timestamps
    end

    # Fingerprints of pictures that must never be shown (see Moderation::PictureHash).
    create_table :blocked_pictures do |t|
      t.string :fingerprint, null: false
      t.string :note
      t.timestamps
    end
    add_index :blocked_pictures, :fingerprint
  end
end
