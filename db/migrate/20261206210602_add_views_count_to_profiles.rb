class AddViewsCountToProfiles < ActiveRecord::Migration[8.1]
  def change
    add_column :profiles, :views_count, :integer, default: 0, null: false
  end
end
