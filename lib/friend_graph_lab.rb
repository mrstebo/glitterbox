# Tools for trying out the friend graph at a size the seeds never reach:
# making a big made-up network, timing SQL against Neo4j, and six degrees of
# separation. For development only (see lib/tasks/friend_graph.rake).
module FriendGraphLab
  # How we know who's made up: their (never-used) email addresses are all here.
  EMAIL_DOMAIN = "lab.glitterbox.example"

  def self.users = User.where("email_address LIKE ?", "%@#{EMAIL_DOMAIN}")
  def self.members = Profile.where(user_id: users.select(:id))
end
