class CreateUpvotes < ActiveRecord::Migration[8.1]
  def change
    create_table :upvotes do |t|
      t.references :voter, null: false, foreign_key: { to_table: :profiles }
      t.references :profile, null: false, foreign_key: true
      # Where the vote came from, for spotting sock puppets (see Ranking). It's
      # personal data, so it's cleared once the vote is too old to count.
      t.string :ip_address
      t.timestamps

      # One upvote each: the database says no to a second one, whatever the app does.
      t.index %i[voter_id profile_id], unique: true
      t.index %i[profile_id created_at]
      t.check_constraint "voter_id <> profile_id", name: "upvotes_not_yourself"
    end
  end
end
