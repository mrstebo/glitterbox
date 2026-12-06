class CreateBulletins < ActiveRecord::Migration[8.1]
  def change
    # A short post to all your friends. It stays "checking" until the text
    # check has run, then it's "shown" or "hidden".
    create_table :bulletins do |t|
      t.references :profile, null: false, foreign_key: true
      t.text :body, null: false
      t.string :state, null: false, default: "checking"
      t.json :scores, null: false, default: {}
      t.timestamps
    end
    add_index :bulletins, %i[state created_at]

    add_reference :moderation_cases, :bulletin, foreign_key: true
  end
end
