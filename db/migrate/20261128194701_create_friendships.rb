class CreateFriendships < ActiveRecord::Migration[8.1]
  def change
    # A request from one profile to another, waiting for an answer.
    create_table :friend_requests do |t|
      t.references :requester, null: false, foreign_key: { to_table: :profiles }
      t.references :recipient, null: false, foreign_key: { to_table: :profiles }
      t.timestamps
    end
    add_index :friend_requests, %i[requester_id recipient_id], unique: true
    add_check_constraint :friend_requests, "requester_id <> recipient_id", name: "friend_requests_not_yourself"

    # A friendship is stored as two rows, one in each direction (A→B and B→A),
    # always written and removed together. "Who are my friends?" is then a plain
    # lookup on profile_id.
    create_table :friendships do |t|
      t.references :profile, null: false, foreign_key: true
      t.references :friend, null: false, foreign_key: { to_table: :profiles }
      t.timestamps
    end
    add_index :friendships, %i[profile_id friend_id], unique: true
    add_check_constraint :friendships, "profile_id <> friend_id", name: "friendships_not_yourself"

    # The Top 8: which friends, in which order.
    create_table :top_friends do |t|
      t.references :profile, null: false, foreign_key: true
      t.references :friend, null: false, foreign_key: { to_table: :profiles }
      t.integer :position, null: false
      t.timestamps
    end
    add_index :top_friends, %i[profile_id friend_id], unique: true
    add_index :top_friends, %i[profile_id position], unique: true
    add_check_constraint :top_friends, "position BETWEEN 1 AND 8", name: "top_friends_position_range"
  end
end
