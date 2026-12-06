class CreateWaitlistEntries < ActiveRecord::Migration[8.1]
  def change
    # People waiting for the doors to open, and the username each is holding.
    # No IP addresses or anything else: just enough to email them once.
    create_table :waitlist_entries do |t|
      t.string :email, null: false
      t.string :username, null: false
      t.datetime :confirmed_at
      t.datetime :notified_at
      t.timestamps
    end
    add_index :waitlist_entries, :email, unique: true
    add_index :waitlist_entries, :username
  end
end
