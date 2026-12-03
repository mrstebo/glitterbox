class CreateCompetitions < ActiveRecord::Migration[8.1]
  def change
    create_table :competitions do |t|
      t.string :title, null: false
      t.string :slug, null: false, index: { unique: true }
      t.text :description, null: false, default: ""
      # A key from Competition::THEMES, which says which seasonal pattern it unlocks.
      t.string :theme, null: false
      # The phases come from these dates: entries, then voting, then counting.
      t.datetime :entries_open_at, null: false
      t.datetime :voting_opens_at, null: false
      t.datetime :voting_closes_at, null: false
      t.datetime :finished_at
      t.references :created_by, foreign_key: { to_table: :users }
      t.timestamps

      t.check_constraint "entries_open_at < voting_opens_at AND voting_opens_at < voting_closes_at", name: "competitions_dates_in_order"
    end
  end
end
