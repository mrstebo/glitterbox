class CreateCompetitionVotes < ActiveRecord::Migration[8.1]
  def change
    create_table :competition_votes do |t|
      t.references :competition, null: false, foreign_key: true
      t.references :voter, null: false, foreign_key: { to_table: :profiles }
      t.references :competition_entry, null: false, foreign_key: true
      # Where the vote came from, for spotting sock puppets (see VoteRules).
      t.string :ip_address
      t.timestamps

      # One pick each per competition. Changing your mind changes the row.
      t.index %i[competition_id voter_id], unique: true
    end
  end
end
