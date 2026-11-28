class CreateProfiles < ActiveRecord::Migration[8.1]
  def change
    create_table :profiles do |t|
      t.references :user, index: { unique: true }, null: false, foreign_key: true
      t.string :username, null: false
      t.string :display_name, null: false
      t.text :about_me

      t.timestamps
    end
    add_index :profiles, :username, unique: true
  end
end
