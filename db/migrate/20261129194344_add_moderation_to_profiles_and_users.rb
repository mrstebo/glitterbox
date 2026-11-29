class AddModerationToProfilesAndUsers < ActiveRecord::Migration[8.1]
  def change
    # People who can see the moderation queue and act on it.
    add_column :users, :moderator, :boolean, default: false, null: false

    # Parts of a profile a moderator (or the classifier) has hidden: "avatar",
    # "about_me", "interests". The rest of the profile still shows.
    add_column :profiles, :hidden_parts, :json, default: [], null: false
    add_column :profiles, :suspended_at, :datetime
    # A digest of each piece of text when it was last checked, so saving
    # without changing it doesn't check it again.
    add_column :profiles, :checked_digests, :json, default: {}, null: false
  end
end
