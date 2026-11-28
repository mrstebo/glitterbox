class AddWidgetsToProfiles < ActiveRecord::Migration[8.1]
  def change
    add_column :profiles, :mood, :string
    add_column :profiles, :interests, :json, null: false, default: {}
    add_column :profiles, :now_playing_url, :string
    add_column :profiles, :layout, :json, null: false, default: {}
  end
end
