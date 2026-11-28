# Glitterbox's "Tom": Daisy, everyone's first friend. New profiles befriend her
# automatically (see Profile#befriend_the_first_friend). This also befriends any
# profiles that were made before she existed. Safe to run more than once.

daisy_user = User.find_or_create_by!(email_address: "daisy@glitterbox.example") do |user|
  user.password = SecureRandom.base58(24) # nobody signs in as Daisy
end

daisy = daisy_user.profile || daisy_user.create_profile!(username: Profile::FIRST_FRIEND, display_name: "Daisy 🐾")

daisy.update!(
  about_me: "Woof! I'm Daisy, everyone's first friend on Glitterbox. 🐾<br><br>" \
            "I like <b>walks</b>, naps in the sun, and anyone holding a treat.",
  mood: "happy",
  interests: {
    "general" => "Walks, naps, squeaky toys, sitting on the sofa I'm not allowed on",
    "music" => "Whatever's playing when the treats come out",
    "movies" => "Anything with a dog in it (the dog had better be OK)",
    "books" => "I mostly chew them"
  },
  # Matching the photo: her purple collar, and the teal wall behind her.
  theme: { accent: "#b37dff", text: "#f2fbff", background: "#0b3a45", font: "rounded", pattern: "starfield" },
  layout: { "template" => "sidebar-right", "sections" => { "main" => %w[about_me interests], "side" => %w[mood top_friends] } }
)

Profile.where.not(id: daisy.id).find_each do |profile|
  next if profile.friends_with?(daisy)

  Friendship.create_between!(profile, daisy)
  next_place = (profile.top_friend_places.maximum(:position) || 0) + 1
  profile.top_friend_places.create!(friend: daisy, position: next_place) if next_place <= TopFriend::LIMIT
end

puts "Daisy has #{daisy.friends.count} friends."
