class AddThemeToProfiles < ActiveRecord::Migration[8.1]
  def change
    add_column :profiles, :theme, :json, null: false, default: {}
  end
end
