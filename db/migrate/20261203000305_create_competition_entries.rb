class CreateCompetitionEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :competition_entries do |t|
      t.references :competition, null: false, foreign_key: true
      t.references :profile, null: false, foreign_key: true
      # How the profile looked when it was entered (see CompetitionEntry). The
      # picture is copied into an attachment of its own.
      t.json :snapshot, null: false, default: {}
      t.integer :votes_counted
      t.integer :place
      t.datetime :disqualified_at
      t.string :disqualified_reason
      t.timestamps

      t.index %i[competition_id profile_id], unique: true
    end
  end
end
