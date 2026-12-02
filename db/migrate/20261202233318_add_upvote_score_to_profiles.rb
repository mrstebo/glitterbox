class AddUpvoteScoreToProfiles < ActiveRecord::Migration[8.1]
  def change
    # Every upvote, for the number on the card.
    add_column :profiles, :upvotes_count, :integer, default: 0, null: false
    # The votes that count, faded by age (see Ranking). Worked out in the background.
    add_column :profiles, :upvote_score, :float, default: 0.0, null: false
    add_index :profiles, :upvote_score
  end
end
