class CreateAnnouncements < ActiveRecord::Migration[8.1]
  def change
    # News from the moderators, on the home page between two dates.
    create_table :announcements do |t|
      t.string :title, null: false
      t.text :body, null: false, default: ""
      t.datetime :starts_at, null: false
      t.datetime :ends_at
      t.references :created_by, foreign_key: { to_table: :users }
      t.timestamps
    end
    add_index :announcements, %i[starts_at ends_at]
  end
end
