class AddShowOnHomeToProfiles < ActiveRecord::Migration[8.1]
  def change
    # People choose to be featured on the home page. Nobody is, unless they do.
    add_column :profiles, :show_on_home, :boolean, default: false, null: false
    add_index :profiles, :show_on_home
  end
end
